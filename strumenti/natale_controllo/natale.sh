#!/usr/bin/env bash
# Solo letture pubbliche: enigmi approvati a tema Natale e quelli con soluzione pannolino.
set -u
B=https://affinity.sascau1607.workers.dev
curl -s -m 60 "$B/api/enigmi?approvati=1" -o /tmp/appr.json -w "approvati HTTP %{http_code}\n"
python3 - <<'P'
import json,collections
d=json.load(open('/tmp/appr.json'))['enigmi']
print('approvati',len(d))
print('chiavi esempio',sorted(d[0].keys()))
print('temi',collections.Counter(str(e.get('tema')) for e in d).most_common(30))
nat=[e for e in d if 'natal' in str(e.get('tema','')).lower()]
print('NATALE',len(nat))
for e in sorted(nat,key=lambda e:e['parola']):
    print('=',e['parola'],'|',e.get('id'),'|',' / '.join(e.get('indizi',[]))[:230])
for e in d:
    if 'pannolin' in e['parola'].lower():
        print('PANNOLINO',json.dumps(e,ensure_ascii=False)[:800])
P
