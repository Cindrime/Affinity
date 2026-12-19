#!/bin/bash
# Rigenera data/affinita/ con i giudizi «più parole» (18/12/2026) sopra quelli di prima.
# Stesso comando di strumenti/traduzioni_enigmi/rigenera_affinita.sh (che riproduce identica la versione 99c3dfbe7975), più:
#   --triage   anche out_piu (parole degli indizi, saltate, nuove, più usate)
#   --rigiudica out_rig (punteggi sospetti rigiudicati: il nuovo giudizio sostituisce il vecchio)
#   --vicine   anche out_nuove (parole che il gioco non conosceva, con l'equivalente)
# Uso (dalla radice della repo): bash strumenti/affinita_mira/piu_parole/rigenera.sh cartella_uscita_pod
#   cartella_uscita_pod = uscita/ del pod (out_rig.jsonl.xz, out_piu.jsonl.xz, out_nuove.jsonl.xz, MD5)
set -eu
U=${1:?cartella uscita del pod}; P=${DATI_PRIVATI:-/mnt/project-files/allusive-affinita-mira}; TR=${TRADUZIONI:-$P/traduzioni}; T=$(mktemp -d)
(cd $U && md5sum -c MD5)
xz -dc $P/vicine_finale_tutte.jsonl.xz > $T/vt.jsonl
xz -dc $P/vicine_ext_tutte.jsonl.xz > $T/ve.jsonl
xz -dc $TR/vicine_traduzioni.jsonl.xz > $T/vn.jsonl
for x in out_rig out_piu out_nuove; do if [ -s $U/$x.jsonl.xz ]; then xz -dc $U/$x.jsonl.xz > $T/$x.jsonl; else : > $T/$x.jsonl; fi; done
python3 strumenti/traduzioni_enigmi/server_con_traduzioni.py ${SERVER_ENIGMI:-$P/server_enigmi.json} $TR/traduzioni_filtrate.json $T/server.json
node --max-old-space-size=12000 strumenti/affinita_mira/applica.mjs $P/punteggi_tutti.jsonl --verifica $P/verifica_no.jsonl \
  --traduzioni $P/traduzioni_finale.json --vicine $P/vicine_finale.jsonl,$T/out_nuove.jsonl --server $T/server.json \
  --triage $T/vt.jsonl,$T/ve.jsonl,$T/vn.jsonl,$T/out_piu.jsonl --rigiudica $T/out_rig.jsonl
rm -rf $T
