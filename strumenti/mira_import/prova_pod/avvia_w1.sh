#!/bin/bash
# METODO W1 (il migliore nella prova B300 del 14/12): prompt di base di Andrei (enigmi_v3_config.json, invariato)
# + motivo dello scarto passato al tentativo successivo (V3_FEEDBACK=1, ultimi 2) + 24.000 token di ragionamento
# (V3_MAX_TOKEN_GEN=24000, ragionamento NON accorciato) + 32 parole in parallelo.
# Misura B300 (vLLM FP8, 9,29 $/h, GPU divisa con altre 2 prove): 102 parole in 13,8 min, 57 passate (56%),
# 4,1 enigmi/min, 0,037 $/enigma, ~137k token generati per enigma passato.
# vLLM deve essere già acceso (lo script NON lo avvia né lo spegne).
# Uso: bash avvia_w1.sh URL MODELLO PREZZO_ORA [POSTI=32] [LANCIO_S=600] [TETTO_S=900]
# Esito: /workspace/prova_w1/risultato.json e pronti.json (da mettere in strumenti/mira_import/enigmi/ + indice.json).
set -u; URL=${1:?url}; MOD=${2:?modello}; P=${3:?prezzo}; N=${4:-32}; L=${5:-600}; T=${6:-900}
D=/workspace/prova_w1; mkdir -p $D/codice; cd $D
R=https://raw.githubusercontent.com/Cindrime/Affinity/main
for f in strumenti/mira/enigmi_v2.py strumenti/mira/enigmi_v3.py strumenti/mira/enigmi_v3_config.json strumenti/mira/concetti.py strumenti/enigmi_nuovi/concetti_15000.json \
         strumenti/mira_import/prova_pod/gia_inviate.json; do
  curl -fsSL -o codice/$(basename $f) $R/$f || { echo "FALLITO $f" > errore.txt; exit 1; }; done
for f in stato.py prova_enigmi.py; do curl -fsSL -o $f $R/strumenti/mira_import/prova_pod/$f || { echo "FALLITO $f" > errore.txt; exit 1; }; done
# parole: i prossimi CONCETTI liberi del catalogo dei 15.000, dal lotto 1 (con AFFINITY_TOKEN salta anche coda e già provati).
# Se c'è già codice/parole_nuove.json preparato prima (concetti.py --uscita o lotto_mira.py) si usa quello.
[ -s codice/parole_nuove.json ] || python3 codice/concetti.py --numero ${CONCETTI:-200} --uscita codice/parole_nuove.json > parole.txt 2>&1 ||
  { echo "ELENCO PAROLE FALLITO: $(tail -1 parole.txt)" > errore.txt; exit 1; }
grep -q V3_FEEDBACK codice/enigmi_v3.py || { echo "enigmi_v3.py senza V3_FEEDBACK" > errore.txt; exit 1; }
curl -fs -m 10 ${URL%/v1/*}/health >/dev/null || { echo "vLLM NON RISPONDE su $URL" > errore.txt; exit 1; }
IN_ORDINE=1 V3_FEEDBACK=1 V3_FEEDBACK_N=2 V3_MAX_TOKEN_GEN=24000 nohup python3 prova_enigmi.py $URL $MOD $N $L $T $P > log.txt 2>&1 &
echo "W1 partita pid $! $(date -u +%T)"
