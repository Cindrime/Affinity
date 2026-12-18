# Applica i testi rivisti ai casi 11-16 GIÀ nel gioco (solo testo, approvazione e copertine restano). Serve il segreto AFFINITY_TOKEN.
import json, os, sys, urllib.request
S = "https://affinity.sascau1607.workers.dev"
T = os.environ.get("T", "")
if not T: sys.exit("SEGRETO AFFINITY_TOKEN MANCANTE")
rev = json.load(open("docs/revisioni-detective/casi-11-16.json"))["revisioni"]
ko = 0
for r in rev:
    corpo = json.dumps([{"id": r["id"], "caso": r["caso"], "traduzioni": r["traduzioni"]}]).encode()
    req = urllib.request.Request(S + "/api/casi-testo?k=" + T, data=corpo, method="POST", headers={"content-type": "application/json", "User-Agent": "AllusiveCasi/1.0"})
    e = json.load(urllib.request.urlopen(req, timeout=90))["esiti"][0]
    print(r["id"], e); ko += 0 if e.get("salvato") else 1
sys.exit(1 if ko else 0)
