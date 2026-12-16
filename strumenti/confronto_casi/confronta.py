import json, os, urllib.request
S = "https://affinity.sascau1607.workers.dev"
rev = json.load(open("docs/revisioni-detective/casi-11-16.json"))["revisioni"]
req = urllib.request.Request(S + "/api/casi-revisione?filtro=tutti&k=" + os.environ.get("T", ""), headers={"User-Agent": "AllusiveConfronto/1.0"})
live = {c["id"]: c for c in json.load(urllib.request.urlopen(req, timeout=60))["casi"]}
for r in rev:
    c = live.get(r["id"]); n = r["caso"]
    if not c:
        print(r["id"], "NON TROVATO nel gioco"); continue
    diff = [k for k in ("titolo", "intro", "colpevole", "movente", "finale") if c.get(k) != n.get(k)]
    cap = [i + 1 for i, (a, b) in enumerate(zip(c.get("capitoli", []), n["capitoli"])) if a.get("testo") != b.get("testo") or a.get("parola") != b.get("parola") or a.get("indizi") != b.get("indizi")]
    print(r["id"], c.get("titolo"), "| stato:", c.get("stato"), "| capitoli:", len(c.get("capitoli", [])), "vs", len(n["capitoli"]),
          "| campi diversi:", diff or "nessuno", "| capitoli diversi:", cap or "nessuno", "| lingue salvate:", sorted((c.get("lingue") or {}).keys()))
