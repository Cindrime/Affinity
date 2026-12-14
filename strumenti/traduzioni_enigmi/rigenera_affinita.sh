#!/bin/bash
# Rigenera data/affinita/ con le lingue nuove degli enigmi tradotti da Mira (14/12/2026).
# Stesso comando che ha prodotto la versione dati 0aecf5e23cb7 (PR 800), verificato identico il 14/12, più:
#   --server con le lingue nuove e --triage anche con le coppie delle soluzioni nuove (vicine_traduzioni).
# Uso (dalla radice della repo): bash strumenti/traduzioni_enigmi/rigenera_affinita.sh cartella_rientro
#   cartella_rientro = i file di uscita/ del pod (traduzioni.json, vicine_traduzioni.jsonl.xz)
set -eu
R=${1:?cartella dei file tornati dal pod}; P=${DATI_PRIVATI:-/mnt/project-files/allusive-affinita-mira}; T=$(mktemp -d)
xz -dc $P/vicine_finale_tutte.jsonl.xz > $T/vt.jsonl
xz -dc $P/vicine_ext_tutte.jsonl.xz > $T/ve.jsonl
xz -dc $R/vicine_traduzioni.jsonl.xz > $T/vn.jsonl
python3 strumenti/traduzioni_enigmi/server_con_traduzioni.py ${SERVER_ENIGMI:-$P/server_enigmi.json} $R/traduzioni.json $T/server.json
node --max-old-space-size=8000 strumenti/affinita_mira/applica.mjs $P/punteggi_tutti.jsonl --verifica $P/verifica_no.jsonl \
  --traduzioni $P/traduzioni_finale.json --vicine $P/vicine_finale.jsonl --server $T/server.json \
  --triage $T/vt.jsonl,$T/ve.jsonl,$T/vn.jsonl
rm -rf $T
