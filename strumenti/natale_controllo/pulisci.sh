#!/usr/bin/env bash
# Toglie il tema «Natale» agli enigmi fuori tema e toglie dal gioco quelli con parola sbagliata. Legge prima, poi scrive.
set -euo pipefail
[ -n "${T:-}" ] || { echo "SEGRETO AFFINITY_TOKEN MANCANTE"; exit 1; }
S=https://affinity.sascau1607.workers.dev
KEEP="724 623 706 491 497 682 485 704 520 321 318 696 498 511 512 627 400 286 739 753 275 725 364 638 630 488"
TOGLI="719 660 735 667 628 677 632 642"
curl -s -m 60 "$S/api/enigmi?approvati=1" -o appr.json
python3 - "$KEEP" "$TOGLI" <<'P'
import json,sys
keep={'aehtra-'+x for x in sys.argv[1].split()}; togli=['aehtra-'+x for x in sys.argv[2].split()]
d=json.load(open('appr.json'))['enigmi']
nat=[e['id'] for e in d if e.get('tema')=='Natale']
fuori=[i for i in nat if i not in keep and i not in togli]
print('Natale',len(nat),'tengo',len([i for i in nat if i in keep]),'tolgo dal gioco',len(togli),'solo tema tolto',len(fuori))
json.dump({'ids':fuori+togli,'tema':None,'soloSeTema':'Natale','togli':togli,'motivo':'parola sbagliata (controllo Speciale Natale 15/12)'},open('corpo.json','w'))
P
curl -sS -m 120 -A AllusiveNatale/1.0 -X POST -H 'content-type: application/json' --data @corpo.json "$S/api/enigmi-tema?k=$T" | tee esito.json | python3 -c "import sys,json;d=json.load(sys.stdin);print('fatti',len(d['fatti']),'tolti',len(d['tolti']),'saltati',d['saltati'])"
sleep 5
curl -s -m 60 "$S/api/enigmi?approvati=1" -o dopo.json
python3 - <<'P'
import json
d=json.load(open('dopo.json'))['enigmi']
n=[e['parola'] for e in d if e.get('tema')=='Natale']
print('DOPO: approvati',len(d),'Natale',len(n)); print(sorted(n))
print('pannolino ancora Natale?', any(e['parola']=='pannolino' and e.get('tema')=='Natale' for e in d), '| pannolino ancora nel gioco?', any(e['parola']=='pannolino' for e in d))
P
