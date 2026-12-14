#!/bin/bash
# Traduzioni degli enigmi approvati solo in italiano + coppie di affinità delle soluzioni nuove (14/12/2026, sì di Andrei:
# «Codice ora, poi B300 a fine training»). SOLO dopo che l'addestramento sulla B300 è finito e il thread dell'addestramento
# dà il via: usa il 90% della memoria della GPU.
# Uso sul pod: bash avvia_b300.sh [PAR_TRADUZIONI] [PAR_COPPIE]    (log in /workspace/traduzioni_enigmi/log.txt)
# Fasi (riprendibili: rilanciando, ognuna riparte da dove era arrivata):
#   1. vLLM FP8 (Mira base, stesso modello e versione della prova B300/H200), contesto 32k perché la revisora ragiona
#   2. traduci.py: soluzione, resa, revisora, giocatore, correzioni → traduzioni.json
#   3. prepara_coppie.py + vicine_pod.py (6.150 parole più vicine) + mira_tutte.py (GENERA=1) → coppie/vicine.jsonl
#   4. archivi compressi con md5 in uscita/ e FINE
set -u; PT=${1:-48}; PC=${2:-128}; D=/workspace/traduzioni_enigmi; L=$D/log.txt; mkdir -p $D/codice/strumenti/mira $D/codice/strumenti/traduzioni_enigmi $D/dati $D/coppie $D/uscita; cd $D
RAW=${ALLUSIVE_RAW:-https://raw.githubusercontent.com/Cindrime/Affinity/main}
echo "inizio $(date -u +%FT%TZ)" >> $L
for f in strumenti/mira/enigmi_v2.py strumenti/traduzioni_enigmi/traduci.py strumenti/traduzioni_enigmi/prepara_coppie.py strumenti/traduzioni_enigmi/giudicate.json; do
  curl -fsSL -o codice/$f $RAW/$f || { echo "FALLITO $f" >> $L; exit 1; }; done
for f in vicine_pod.py mira_tutte.py; do curl -fsSL -o codice/$f $RAW/strumenti/affinita_mira/$f || { echo "FALLITO $f" >> $L; exit 1; }; done
for l in en es pt fr de; do
  [ -s dati/vocabolario-$l.txt ] || curl -fsSL -o dati/vocabolario-$l.txt $RAW/data/motore/$l/vocabolario.txt || { echo "FALLITO voc $l" >> $L; exit 1; }
  [ -s dati/vettori-$l.bin ] || curl -fsSL -o dati/vettori-$l.bin $RAW/data/motore/$l/vettori.bin || { echo "FALLITO vettori $l" >> $L; exit 1; }
  cp -n dati/vocabolario-$l.txt $D/vocabolario-$l.txt; done
# ---- 1. vLLM (come prova_b300/avvia_prova.sh: se /root/vv e /root/m8 ci sono già, niente download)
VV=${VLLM_ENV:-/root/vv}; M=${MODELLO_DIR:-/root/m8}; VERS="vllm>=0.35.0rc1.dev984,<0.35.0rc2"
if ! curl -fs 127.0.0.1:8200/health >/dev/null; then
  if [ -x $VV/bin/vllm ]; then . $VV/bin/activate
  else pip install -q uv 2>/dev/null; uv venv -p 3.12 $D/venv >> $L 2>&1; . $D/venv/bin/activate
    uv pip install --pre "$VERS" --torch-backend=auto --extra-index-url https://wheels.vllm.ai/nightly --index-strategy unsafe-best-match > $D/pip.log 2>&1; fi
  if [ ! -f $M/config.json ]; then M=/dev/shm/qwen4fp8; mkdir -p $M
    uv pip install -q "huggingface_hub[hf_xet]" numpy && hf download Qwen/Qwen4-35B-A3B-FP8 --local-dir $M > $D/hf.log 2>&1; fi
  nohup vllm serve $M --served-model-name mira-base --trust-remote-code --enable-prefix-caching \
    --max-model-len 32768 --gpu-memory-utilization 0.90 --host 127.0.0.1 --port 8200 \
    --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}' > $D/vllm.log 2>&1 &
  for i in $(seq 1 360); do curl -fs 127.0.0.1:8200/health >/dev/null && break; sleep 5; done
  curl -fs 127.0.0.1:8200/health >/dev/null || { echo "VLLM NON PARTE $(date -u +%FT%TZ)" >> $L; tail -40 $D/vllm.log >> $L; exit 1; }
fi
echo "vllm pronto $(date -u +%FT%TZ)" >> $L
# la revisora ragiona (fino a 12.000 token): un vLLM già acceso con contesto corto farebbe fallire tutte le lingue
ML=$(curl -fs 127.0.0.1:8200/v1/models | python3 -c "import sys,json; print(json.load(sys.stdin)['data'][0].get('max_model_len',0))" 2>/dev/null || echo 0)
[ "${ML:-0}" -ge 20000 ] || { echo "VLLM CON CONTESTO $ML (serve >= 20000): spegnerlo e rilanciare questo script $(date -u +%FT%TZ)" >> $L; exit 1; }
python3 -c "import numpy" 2>/dev/null || pip install -q numpy
URL=http://127.0.0.1:8200/v1/chat/completions
# ---- 2. traduzioni
if [ ! -f $D/log/FINE_TRADUZIONI ]; then
  MIRA_URL=$URL python3 codice/strumenti/traduzioni_enigmi/traduci.py $D $PT > $D/traduzioni.txt 2>&1
fi
[ -f $D/log/FINE_TRADUZIONI ] || { echo "TRADUZIONI NON FINITE $(date -u +%FT%TZ)" >> $L; tail -20 $D/traduzioni.txt >> $L; exit 1; }
echo "traduzioni finite $(date -u +%FT%TZ) $(cat $D/log/FINE_TRADUZIONI)" >> $L
# ---- 3. coppie delle soluzioni nuove (stesso metodo delle affinità del 14/12: vicine + giudizio diretto nella lingua)
python3 codice/strumenti/traduzioni_enigmi/prepara_coppie.py traduzioni.json codice/strumenti/traduzioni_enigmi/giudicate.json dati >> $L 2>&1
[ -s dati/elenco.json.gz ] || python3 codice/vicine_pod.py dati 6150 >> $L 2>&1
if [ ! -f coppie/FINE_TUTTE ]; then
  ELENCO=elenco.json.gz GENERA=1 MASSIMO=6150 FASCIA=2150 LOTTO=150 MODELLO=fp8 LINGUE=en,es,pt,fr,de \
    python3 codice/mira_tutte.py dati coppie $URL $PC > coppie.txt 2>&1
fi
[ -f coppie/FINE_TUTTE ] || { echo "COPPIE NON FINITE $(date -u +%FT%TZ)" >> $L; tail -20 coppie.txt >> $L; exit 1; }
# ---- 4. archivi
cp traduzioni.json uscita/traduzioni.json
xz -9 -T0 -c registro.jsonl > uscita/registro.jsonl.xz
xz -9 -T0 -c coppie/vicine.jsonl > uscita/vicine_traduzioni.jsonl.xz
[ -f coppie/genera.jsonl ] && xz -9 -c coppie/genera.jsonl > uscita/genera_traduzioni.jsonl.xz
cp dati/soluzioni.json uscita/soluzioni_nuove.json
(cd uscita && md5sum * > MD5)
echo "TUTTO FINITO $(date -u +%FT%TZ) lotti $(wc -l < coppie/vicine.jsonl)" >> $L
touch $D/FINE
