#!/bin/bash
# Rigenera data/affinita/ con i giudizi «più parole» (18-19/12/2026) sopra quelli di prima.
# Stesso comando di strumenti/traduzioni_enigmi/rigenera_affinita.sh (che riproduce identica la versione 99c3dfbe7975), più,
# per ogni cartella di uscita del pod (primo giro 18/12, secondo giro 19/12, …):
#   --triage    out_piu (parole degli indizi, saltate, nuove, più usate) e out_zeri (parole senza punteggio rigiudicate una per
#               una: solo i numeri sopra 0, lo 0 vuol dire «nessun legame» come prima)
#   --rigiudica out_rig (punteggi sospetti rigiudicati: il nuovo giudizio sostituisce il vecchio)
#   --vicine    out_nuove (parole che il gioco non conosceva, con l'equivalente)
# Uso (dalla radice della repo): [MINIMO=20] bash strumenti/affinita_mira/piu_parole/rigenera.sh cartella_uscita [cartella_uscita2 …]
# Dati in uso dal 19/12: MINIMO=20 bash … piu_parole_20261218 piu_parole_20261219/uscita
# Dal 19/12 pomeriggio i legami sotto MINIMO vanno nei pezzi del server (--solo-server), non nel file dell'app.
# SOLO_APP=1 = come la mattina del 19/12 (deboli buttati: versione cbfd0ad25c5a).
set -eu
[ $# -ge 1 ] || { echo "serve almeno una cartella di uscita"; exit 1; }
P=${DATI_PRIVATI:-/mnt/project-files/allusive-affinita-mira}; TR=${TRADUZIONI:-$P/traduzioni}; T=$(mktemp -d)
xz -dc $P/vicine_finale_tutte.jsonl.xz > $T/vt.jsonl
xz -dc $P/vicine_ext_tutte.jsonl.xz > $T/ve.jsonl
xz -dc $TR/vicine_traduzioni.jsonl.xz > $T/vn.jsonl
TRI=$T/vt.jsonl,$T/ve.jsonl,$T/vn.jsonl; RIG=; SRV=; VIC=$P/vicine_finale.jsonl; k=0
for U in "$@"; do
  (cd $U && md5sum -c MD5)
  k=$((k + 1))
  for x in out_rig out_piu out_nuove out_zeri; do
    if [ -s $U/$x.jsonl.xz ]; then xz -dc $U/$x.jsonl.xz > $T/$x.$k.jsonl; else : > $T/$x.$k.jsonl; fi; done
  python3 -c "
import json, sys
with open(sys.argv[2], 'w') as o:
    for r in open(sys.argv[1]):
        d = json.loads(r); d['r'] = {w: v for w, v in d.get('r', {}).items() if v > 0}; d.pop('w', None)
        if d['r']: o.write(json.dumps(d, ensure_ascii=False) + '\n')" $T/out_zeri.$k.jsonl $T/zeri.$k.jsonl
  # MINIMO (19/12): dalla seconda cartella in poi tiene solo i legami da MINIMO in su (le parole lontane e comuni del secondo giro
  # sono per l'85% legami «deboli» 10-19: tenerli tutti porterebbe il file dell'app da ~50 a ~150 MB e il telefono lo legge intero)
  if [ $k -ge 2 ] && [ ${MINIMO:-0} -gt 0 ]; then
    python3 -c "
import json, sys
m = int(sys.argv[3]); n = t = 0
with open(sys.argv[2], 'w') as o, open(sys.argv[5], 'w') as od:
    for r in open(sys.argv[1]):
        d = json.loads(r); t += len(d['r']); deb = {w: v for w, v in d['r'].items() if 0 < v < m}
        d['r'] = {w: v for w, v in d['r'].items() if v >= m}; n += len(d['r'])
        o.write(json.dumps(d, ensure_ascii=False) + '\n')
        if deb: od.write(json.dumps({'l': d['l'], 's': d['s'], 'r': deb}, ensure_ascii=False) + '\n')
print(f'giro {sys.argv[4]}: tenuti {n} legami su {t} (da {m} in su); gli altri solo sul server')" $T/out_piu.$k.jsonl $T/out_piu_f.$k.jsonl $MINIMO $k $T/deboli.$k.jsonl && mv $T/out_piu_f.$k.jsonl $T/out_piu.$k.jsonl
    # 19/12 (Andrei: «tutti i legami letti dal server»): i legami sotto MINIMO non si buttano, vanno solo nei pezzi del server
    [ "${SOLO_APP:-}" = 1 ] || SRV=${SRV:+$SRV,}$T/deboli.$k.jsonl
  fi
  TRI=$TRI,$T/out_piu.$k.jsonl,$T/zeri.$k.jsonl; RIG=${RIG:+$RIG,}$T/out_rig.$k.jsonl; VIC=$VIC,$T/out_nuove.$k.jsonl
done
python3 strumenti/traduzioni_enigmi/server_con_traduzioni.py ${SERVER_ENIGMI:-$P/server_enigmi.json} $TR/traduzioni_filtrate.json $T/server.json
node --max-old-space-size=${MEMORIA_NODE:-12000} strumenti/affinita_mira/applica.mjs $P/punteggi_tutti.jsonl --verifica $P/verifica_no.jsonl \
  --traduzioni $P/traduzioni_finale.json --vicine $VIC --server $T/server.json --triage $TRI --rigiudica $RIG ${SRV:+--solo-server $SRV}
rm -rf $T
