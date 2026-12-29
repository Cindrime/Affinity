#!/usr/bin/env bash
# Controlla che il server dia i punteggi di Mira (manifesto + file di ogni lingua) e stampa qualche coppia di prova.
set -u
for base in https://cindrime.eu https://affinity.sascau1607.workers.dev; do
  echo "== $base"
  curl -s -m 60 -o /tmp/m.json -w "manifesto HTTP %{http_code} in %{time_total}s\n" "$base/api/affinita/mira"; head -c 400 /tmp/m.json; echo
  for l in it en es pt fr de; do
    curl -s --compressed -m 90 -o /tmp/$l.json -w "$l HTTP %{http_code} %{size_download} byte in %{time_total}s\n" "$base/api/affinita/mira/$l"
    head -c 200 /tmp/$l.json | tr -d '\n' | cut -c1-200; echo
  done
  python3 - <<'P'
import json
try:
    d=json.load(open('/tmp/it.json'))
    print('versione', d.get('versione'), 'enigmi', len(d['soluzioni']))
    for i in ["gen-8107c3ece10fdb221371","aehtra-759","gen-d204680823c1a7f58442"]:
        s=d['soluzioni'].get(i,{}); print(i, {w:s.get(w) for w in ['aglio','sale','frangente','tritatore','campo','agricoltura']})
    # prove del giro «più parole» (18-19/12): candela, neve, pioggia, cane
    for i,ws in [("gen-0081176623181d6a7881",['stoppino','cera','forchetta']),("gen-9c68b05c3103fc607536",['natale','pupazzo']),("gen-0743d2ce2c51e1a524e3",['strada','ombrello','tuono','rugiada']),("p001",['cucciolo','osso','forchetta'])]:
        s=d['soluzioni'].get(i,{}); print('it',i,len(s),'parole',{w:s.get(w) for w in ws})
    for l,i,ws in [('en',"gen-0081176623181d6a7881",['wick','bulb']),('de',"gen-0743d2ce2c51e1a524e3",['donner','weise','schirm'])]:
        e=json.load(open(f'/tmp/{l}.json')); s=e['soluzioni'].get(i,{}); print(l,e.get('versione'),i,len(s),'parole',{w:s.get(w) for w in ws})
except Exception as e: print('file it non leggibile:', e)
P
done
echo "== legami dal server, enigma per enigma (19/12: tutti, anche i deboli che il file del telefono non ha)"
for x in it/gen-8107c3ece10fdb221371 it/gen-0743d2ce2c51e1a524e3 en/gen-0081176623181d6a7881; do
  for b in https://affinity.sascau1607.workers.dev https://cindrime.eu; do
    curl -s --compressed -m 30 -D /tmp/h.txt -o /tmp/e.json -w "$b $x HTTP %{http_code} %{size_download} byte in %{time_total}s\n" "$b/api/affinita/mira/${x%%/*}/enigma/${x#*/}"
    grep -i "^cf-cache-status\|^cache-control\|^age" /tmp/h.txt; head -c 120 /tmp/e.json; echo
  done
  L=${x%%/*} python3 -c "
import json,os
e=json.load(open('/tmp/e.json')); d=json.load(open('/tmp/'+os.environ['L']+'.json')); app=d['soluzioni'].get(e['id'],{})
r=dict(x.split('\t') for x in (e['righe'] or '').split('\n')[1:])
print('  versione',e['versione'],'(file',d['versione']+')','legami server',len(r),'file telefono',len(app),'in più',len([w for w in r if w not in app]),
  'uguali',all(int(r.get(w,-1))==v for w,v in app.items()),'esempi',{w:r.get(w) for w in ['agroalimentare','fucile','danneggiamento','tuono','praise','rooster','wick']})
" 2>&1 | tail -1
done
echo "== scala e tetto per lingua (italiano 0 = niente vecchio motore)"
for l in it en de; do python3 -c "import json;d=json.load(open('/tmp/$l.json'));print('$l', d['versione'], d['scala'], d['tetto'])" 2>/dev/null; done
echo "== tempi di risposta (20/12: parole lente nell'Enigma del club) — 5 richieste ciascuna"
for b in https://cindrime.eu https://affinity.sascau1607.workers.dev; do
  curl -s -m 15 -o /tmp/d.json -w "$b disponibilita HTTP %{http_code} in %{time_total}s: " "$b/api/affinita/disponibilita"; cat /tmp/d.json; echo
  for x in it/aehtra-796 it/gen-8107c3ece10fdb221371; do
    for i in 1 2 3 4 5; do
      curl -s --compressed -m 15 -o /tmp/e.json -w "$b $x HTTP %{http_code} %{size_download} byte in %{time_total}s  " "$b/api/affinita/mira/${x%%/*}/enigma/${x#*/}"
      head -c 90 /tmp/e.json | tr -d '\n'; echo
    done
  done
done
echo "== stime (29/12: enigmi nuovi senza voti e parole mai giudicate, anche composte)"
python3 - <<'P'
import json,urllib.request,time,gzip,collections
B='https://cindrime.eu'
def leggi(u):
    r=urllib.request.Request(B+u,headers={'user-agent':'curl/8','accept-encoding':'gzip'}); t=time.time()
    with urllib.request.urlopen(r,timeout=60) as f: b=f.read(); b=gzip.decompress(b) if b[:2]==b'\x1f\x8b' else b
    return json.loads(b),time.time()-t
try:
    d,_=leggi('/api/enigmi?approvati=1'); E=d if isinstance(d,list) else d.get('enigmi') or d.get('elenco') or []
    E=sorted((e for e in E if str(e.get('id','')).startswith('aehtra-')),key=lambda e:-int(e['id'].split('-')[1])); print('approvati aehtra',len(E))
    passo=max(1,len(E)//12)
    for l in ['it','en','es','pt','fr','de']:
        ok=vuoti=0; T=[]
        for e in E[:4]+E[4::passo][:12]:
            try: j,t=leggi(f"/api/affinita/mira/{l}/enigma/{e['id']}"); r=(j.get('righe') or '').split('\n')[1:]; T.append(t)
            except Exception as x: r=[]
            if r: ok+=1
            else: vuoti+=1; print('   senza legami',l,e['id'],e.get('parola'))
            if e in E[:2]: print('  ',l,e['id'],len(r),'legami,',sum(' ' in x for x in r),'con lo spazio, primi:',[x.replace('\t',' ') for x in r[:8]])
        print(l,'con legami',ok,'senza',vuoti,'tempo medio',round(sum(T)/max(1,len(T)),2),'s')
except Exception as e: print('stime non leggibili:',repr(e))
P

# Parole composte (29/12/2026): elenco servito all'app in ogni lingua
echo "== parole composte"
for l in it en es pt fr de; do
  curl -fsS "${BASE_COMPOSTI:-https://cindrime.eu}/api/composti/$l" -o "/tmp/composti-$l.json"
  python3 - "$l" <<'P'
import json, sys
l = sys.argv[1]; j = json.load(open(f"/tmp/composti-{l}.json"))
assert j["lingua"] == l and len(j["voci"]) > 5000, (l, len(j["voci"]))
if l == "it": assert "libero professionista" in j["voci"]
print(l, j["versione"], len(j["voci"]))
P
done
V=$(python3 -c 'import json;print(json.load(open("/tmp/composti-it.json"))["versione"])')
echo "stessa versione: $(curl -s -o /dev/null -w '%{http_code}' "${BASE_COMPOSTI:-https://cindrime.eu}/api/composti/it?v=$V") (atteso 204)"
