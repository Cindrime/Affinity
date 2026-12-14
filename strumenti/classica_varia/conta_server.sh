#!/usr/bin/env bash
# Solo letture pubbliche: quanti enigmi approvati ci sono, quanti in 6 lingue (entrano nella Classica varia)
# e dove sono i 27 enigmi di Mira importati da soli (PR 799).
set -u
B=https://affinity.sascau1607.workers.dev
curl -s -m 60 "$B/api/enigmi?approvati=1" -o /tmp/appr.json -w "approvati HTTP %{http_code}\n"
curl -s -m 60 "$B/api/enigmi" -o /tmp/tutti.json -w "pubblico HTTP %{http_code}\n"
curl -s -m 60 "$B/api/mira-import-stato?nome=2026-12-14_h200_prova.json" -w "\nimport HTTP %{http_code}\n"
python3 - <<'P'
import json
a=json.load(open('/tmp/appr.json'))['enigmi']; t=json.load(open('/tmp/tutti.json'))
L=['it','en','es','pt','fr','de']
cat=json.load(open('apps/gioco/assets/dati/enigmi.json'))
base={e['parola'].strip().lower() for e in cat['enigmi']+cat.get('classicaExtra',[])}
def ha(e,l):
    if l=='it': return True
    x=(e.get('lingue') or {}).get(l) or {}
    return bool(x.get('accettate')) and len(x.get('indizi') or [])>=3
in6=[e for e in a if (e.get('portata') in (None,'internazionale')) and all(ha(e,l) for l in L) and len(e.get('indizi',[]))>=3]
nuove=[e for e in in6 if e['parola'].strip().lower() not in base]
print('approvati', len(a), 'in 6 lingue', len(in6), 'in 6 lingue e parola nuova', len(nuove))
print('totale coda qN', t.get('totale'), 'non approvati (coda+scartati)', len(t.get('scartati',[])))
mira=json.load(open('strumenti/mira_import/enigmi/2026-12-14_h200_prova.json'))
mp={x['parola'] for x in mira}
ok={e['parola'] for e in a if e['parola'] in mp}
print('Mira 27: approvati', len(ok), sorted(ok))
P
curl -s -m 60 "$B/api/difficolta" -o /tmp/diff.json -w "difficolta HTTP %{http_code}\n"
curl -s -m 60 "$B/api/catalogo-modifiche" -o /tmp/mod.json -w "modifiche HTTP %{http_code}\n"
python3 strumenti/classica_varia/simula.py /tmp/appr.json /tmp/diff.json
python3 - <<'P'
import json
m=json.load(open('/tmp/mod.json')); cat=json.load(open('apps/gioco/assets/dati/enigmi.json'))
cl=set(cat['percorsi']['classica']); per={e['id']:e['parola'] for e in cat['enigmi']}
print('chiavi modifiche', {k:(len(v) if hasattr(v,'__len__') else v) for k,v in m.items()})
for k,v in m.items():
    ids=list(v.keys()) if isinstance(v,dict) else (v if isinstance(v,list) else [])
    ids=[i if isinstance(i,str) else (i.get('id') if isinstance(i,dict) else str(i)) for i in ids]
    dentro=[i for i in ids if i in cl]
    print(k, 'nella Classica', len(dentro))
P
