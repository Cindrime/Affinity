#!/usr/bin/env bash
# Solo letture pubbliche dal server: enigmi approvati e stato della coda, per contare le lingue mancanti.
set -u
B=https://affinity.sascau1607.workers.dev
mkdir -p out
curl -s -m 90 "$B/api/enigmi?approvati=1" -o out/approvati.json -w "approvati HTTP %{http_code}\n"
curl -s -m 90 "$B/api/enigmi" -o out/pubblico.json -w "pubblico HTTP %{http_code}\n"
curl -s -m 90 "$B/api/enigmi-conta" -o out/conta.json -w "conta HTTP %{http_code}\n"
cat out/conta.json; echo
python3 - <<'P'
import json
a=json.load(open('out/approvati.json'))['enigmi']
L=['en','es','pt','fr','de']
def ha(e,l):
    x=(e.get('lingue') or {}).get(l) or {}
    return bool(x.get('accettate')) and len(x.get('indizi') or [])>=3
print('approvati', len(a))
for l in L: print(l, 'mancano', sum(1 for e in a if not ha(e,l)))
print('portata', {p: sum(1 for e in a if (e.get('portata') or 'internazionale')==p) for p in {e.get('portata') or 'internazionale' for e in a}})
P
