#!/usr/bin/env python3
# Stato in diretta della prova enigmi: python3 stato.py [PREZZO_ORA]
import collections, glob, json, os, subprocess, time
B = os.path.dirname(os.path.abspath(__file__)); P = float(os.sys.argv[1]) if len(os.sys.argv) > 1 else 0
ds = sorted(glob.glob(B + "/lavori/l*"), key=lambda d: int(d.rsplit("l", 1)[1]))
t0 = min((os.path.getctime(d) for d in ds), default=time.time()); T = time.time() - t0
fin = pas = 0; mot = collections.Counter(); passate = []
for d in ds:
    v = d + "/validati.jsonl"
    if os.path.exists(v) and os.path.getsize(v): pas += 1; passate.append(json.loads(open(v).readline()).get("parola"))
    if os.path.exists(d + "/uscita.json"): fin += 1
    if os.path.exists(d + "/scarti.jsonl"):
        for r in open(d + "/scarti.jsonl"):
            m = json.loads(r).get("motivo", "?"); mot[m.split("(")[0].strip()[:70]] += 1
g = subprocess.run(["nvidia-smi", "--query-gpu=utilization.gpu,memory.used", "--format=csv,noheader"], capture_output=True, text=True).stdout.strip()
print(json.dumps({"minuti": round(T / 60, 1), "parole_lanciate": len(ds), "finite": fin, "passate": pas, "in_corso": len(ds) - fin,
                  "enigmi_al_minuto": round(pas / max(T / 60, 0.1), 2), "costo_finora": round(P * T / 3600, 2), "gpu": g,
                  "passate_parole": passate, "scarti_tentativi": mot.most_common(8),
                  "finito": os.path.exists(B + "/risultato.json")}, ensure_ascii=False))
