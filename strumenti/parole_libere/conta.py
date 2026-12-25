import json, os, sys, urllib.request, urllib.parse
B = "https://affinity.sascau1607.workers.dev"
K = urllib.parse.quote(os.environ.get("AFFINITY_TOKEN", ""))
def get(p):
    return json.load(urllib.request.urlopen(urllib.request.Request(B + p + ("&" if "?" in p else "?") + "k=" + K, headers={"User-Agent": "conta"}), timeout=90))
noti = set(); fonti = {}
def aggiungi(nome, parole):
    s = {p for p in parole if p}; fonti[nome] = len(s); noti.update(s)
cat = json.load(open("apps/gioco/assets/dati/enigmi.json"))
c = set()
for e in cat.get("enigmi", []) + cat.get("classicaExtra", []):
    c.add(e["parola"].lower()); c.update(f.lower() for f in e.get("forme") or [])
aggiungi("catalogo", c)
try:
    aggiungi("revisione", {str(e["parola"]).lower() for e in json.load(open("eco/revisione_catalogo.json")) if isinstance(e, dict) and e.get("parola")})
except Exception as ex: print("revisione", ex)
for nome, p in (("server_approvati", "/api/enigmi?approvati=1"), ("server_tutti_con_coda", "/api/enigmi")):
    try:
        d = get(p); print(nome, "chiavi", list(d.keys()) if isinstance(d, dict) else type(d))
        aggiungi(nome, {str(e["parola"]).lower() for e in d.get("enigmi", []) if e.get("parola")})
    except Exception as ex: print(nome, "ERRORE", ex)
print("parole note per fonte", fonti, "totale unite", len(noti))
tutte = json.load(open("strumenti/enigmi_nuovi/parole_nuove.json"))["parole"]
def note(v): return any(str(x).lower() in noti for x in v["parole"].values())
it = [v for v in tutte if v["parole"].get("it", "").lower() in noti]
anyl = [v for v in tutte if note(v)]
libere = [v for v in tutte if not note(v)]
print("elenco", len(tutte), "| già presenti (parola italiana)", len(it), "| presenti in qualunque lingua", len(anyl), "| LIBERE", len(libere))
print("libere:", ", ".join(next(iter(v["parole"].values())) for v in libere))
