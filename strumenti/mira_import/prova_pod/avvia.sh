#!/bin/bash
# Prova enigmi 10 minuti sul pod con vLLM già acceso (NON lo avvia né lo spegne). Uso: bash avvia.sh URL MODELLO PREZZO_ORA [N]
# Esito: /workspace/prova_enigmi/risultato.json e pronti.json (enigmi passati, formato per strumenti/mira_import/enigmi/).
set -u; URL=${1:?url}; MOD=${2:?modello}; P=${3:?prezzo}; N=${4:-24}; D=/workspace/prova_enigmi; mkdir -p $D/codice; cd $D
R=https://raw.githubusercontent.com/Cindrime/Affinity/main
for f in strumenti/mira/enigmi_v2.py strumenti/mira/enigmi_v3.py strumenti/mira/enigmi_v3_config.json strumenti/enigmi_nuovi/parole_nuove.json; do
  curl -fsSL -o codice/$(basename $f) $R/$f || { echo "FALLITO $f" > errore.txt; exit 1; }; done
B=https://raw.githubusercontent.com/Cindrime/Affinity/claude/project-thread-5anu1x/strumenti/mira_import/prova_pod
curl -fsSL -o stato.py $B/stato.py && curl -fsSL -o prova_enigmi.py $B/prova_enigmi.py && curl -fsSL -o codice/gia_inviate.json $B/gia_inviate.json || { echo "FALLITO prova" > errore.txt; exit 1; }
curl -fs -m 10 ${URL%/v1/*}/health >/dev/null || { echo "vLLM NON RISPONDE su $URL" > errore.txt; exit 1; }
nohup python3 prova_enigmi.py $URL $MOD $N 360 600 $P > log.txt 2>&1 &
echo "partita pid $! $(date -u +%T)"
