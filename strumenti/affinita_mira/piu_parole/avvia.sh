#!/bin/bash
# Più parole giudicate da Mira (18/12/2026, sì di Andrei, tetto 10 $). Sul pod di lavoro (nome «lavoro-…», vLLM FP8):
#   bash avvia.sh SCADENZA_EPOCH [PAR=256]        log: /workspace/piu/log.txt   fine: /workspace/piu/FINE
# SCADENZA = ora (secondi epoch) dopo cui non parte più nessun lotto (tetto di spesa); le fasi già iniziate finiscono.
# Fasi, riprendibili (rilanciando, ognuna riparte da dove era arrivata):
#   1. vLLM FP8 (Mira base, come prova B300/H200 del 14/12)
#   2. prima fascia di elenco_piu (600 parole per soluzione), poi rigiudica.json.gz: punteggi sospetti rigiudicati parola per parola (PROMPT=tutte, PAROLE=1) → out_rig/vicine.jsonl
#   3. mancanti.json: parole che il gioco non conosce → vere? equivalente? (mira_parole.py vicine) → out_nuove/vicine.jsonl
#   4. elenco_piu.json.gz: parole degli indizi, parole saltate, parole nuove, parole più usate (fasce di 600 per soluzione:
#      se il tempo finisce, le parole più importanti sono già fatte) → out_piu/vicine.jsonl
#   5. controllo attese/presenti (controlla.py) e archivi con md5 in uscita/
set -u; SCAD=${1:?scadenza epoch}; PAR=${2:-256}; D=${PIU_DIR:-/workspace/piu}; L=$D/log.txt; mkdir -p $D/codice $D/dati $D/uscita; cd $D
RAW=${ALLUSIVE_RAW:?url raw della repo al commit giusto}
log() { echo "$1 $(date -u +%FT%TZ)" >> $L; }
log "inizio scadenza=$(date -u -d @$SCAD +%T)"
for f in mira_tutte.py mira_parole.py piu_parole/controlla.py; do curl -fsSL -o codice/$(basename $f) $RAW/strumenti/affinita_mira/$f || { log "FALLITO $f"; exit 1; }; done
for f in elenco_piu.json.xz rigiudica.json.gz mancanti.json soluzioni.json; do
  [ -s dati/$f ] || curl -fsSL -o dati/$f $RAW/strumenti/affinita_mira/piu_parole/dati/$f || { log "FALLITO $f"; exit 1; }; done
[ -s dati/elenco_piu.json.gz ] || xz -dc dati/elenco_piu.json.xz | gzip -1 > dati/elenco_piu.json.gz
curl -fsSL -o dati/vocabolario-it.txt $RAW/apps/gioco/assets/dati/vocabolario.txt || { log "FALLITO voc it"; exit 1; }
for l in en es pt fr de; do [ -s dati/vocabolario-$l.txt ] || curl -fsSL -o dati/vocabolario-$l.txt $RAW/data/motore/$l/vocabolario.txt || { log "FALLITO voc $l"; exit 1; }; done
(cd dati && md5sum elenco_piu.json.xz rigiudica.json.gz mancanti.json soluzioni.json >> $L)
# ---- 1. vLLM
URL=http://127.0.0.1:8200/v1/chat/completions
if ! curl -fs 127.0.0.1:8200/health >/dev/null; then
  pip install -q uv 2>/dev/null; [ -x $D/venv/bin/python ] || uv venv -p 3.12 $D/venv >> $L 2>&1; . $D/venv/bin/activate
  M=/dev/shm/qwen4fp8; mkdir -p $M
  if [ ! -f $M/config.json ]; then
    ( uv pip install -q "huggingface_hub[hf_xet]" && hf download Qwen/Qwen4-35B-A3B-FP8 --local-dir $M > $D/hf.log 2>&1; echo "HF_FINE $?" >> $D/hf.log ) &
  fi
  if ! python -c "import vllm" 2>/dev/null; then
    # stessa versione della prova del 14/12; se il canale notturno non l'ha più, l'ultima notturna, poi la stabile
    for V in "vllm>=0.35.0rc1.dev984,<0.35.0rc2" "vllm" ; do
      uv pip install --pre "$V" --torch-backend=auto --extra-index-url https://wheels.vllm.ai/nightly --index-strategy unsafe-best-match >> $D/pip.log 2>&1 \
        && python -c "import vllm" 2>/dev/null && { log "vllm installato: $(python -c 'import vllm;print(vllm.__version__)')"; break; }
      log "vllm $V non installato"
    done
  fi
  wait
  grep -q "HF_FINE 0" $D/hf.log 2>/dev/null || [ -f $M/config.json ] || { log "MODELLO NON SCARICATO"; tail -20 $D/hf.log >> $L; exit 1; }
  log "modello e vllm pronti"
  nohup vllm serve $M --served-model-name mira-base --trust-remote-code --enable-prefix-caching \
    --max-model-len 8192 --max-num-seqs $PAR --gpu-memory-utilization 0.90 --host 127.0.0.1 --port 8200 \
    --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}' > $D/vllm.log 2>&1 &
  for i in $(seq 1 360); do curl -fs 127.0.0.1:8200/health >/dev/null && break; sleep 5; done
  curl -fs 127.0.0.1:8200/health >/dev/null || { log "VLLM NON PARTE"; tail -40 $D/vllm.log >> $L; exit 1; }
  deactivate 2>/dev/null || true
fi
log "vllm pronto"
# ---- 2-4: tre giri al massimo per fase (riprendono i lotti mancanti), mai dopo la scadenza
fase() { # nome uscita env...
  local n=$1 o=$2; shift 2
  for giro in 1 2 3; do
    [ $(date +%s) -ge $SCAD ] && { log "$n: scadenza raggiunta"; return; }
    env "$@" SCADENZA=$SCAD python3 codice/mira_tutte.py dati $o $URL $PAR >> $D/$n.txt 2>&1
    [ -f $o/FINE_TUTTE ] && { log "$n finita (giro $giro): $(wc -l < $o/vicine.jsonl) lotti"; return; }
  done; log "$n: non finita dopo 3 giri"; }
# prima le 600 parole più importanti di ogni soluzione (indizi, saltate, nuove, le più usate), poi i sospetti, poi il resto
if [ ! -f out_piu/FINE_FASCE_1 ] && [ $(date +%s) -lt $SCAD ]; then
  ELENCO=elenco_piu.json.gz LOTTO=150 FASCIA=600 FASCE=1 MODELLO=fp8 SCADENZA=$SCAD python3 codice/mira_tutte.py dati out_piu $URL $PAR >> $D/piu.txt 2>&1
  log "prima fascia: $(wc -l < out_piu/vicine.jsonl) lotti"
fi
fase rigiudica out_rig ELENCO=rigiudica.json.gz PROMPT=tutte PAROLE=1 LOTTO=50 FASCIA=100000 MODELLO=fp8
if [ $(date +%s) -lt $SCAD ] && [ ! -f out_nuove/FINE ]; then
  python3 codice/mira_parole.py vicine dati/mancanti.json out_nuove $URL 64 >> $D/nuove.txt 2>&1 && touch out_nuove/FINE
  log "parole nuove: $(wc -l < out_nuove/vicine.jsonl) righe"
fi
fase piu out_piu ELENCO=elenco_piu.json.gz LOTTO=150 FASCIA=600 MODELLO=fp8
# ---- 5. controllo e archivi
python3 codice/controlla.py dati out_rig out_piu out_nuove > uscita/controllo.json 2>> $L; cat uscita/controllo.json >> $L
for x in out_rig out_piu out_nuove; do [ -s $x/vicine.jsonl ] && xz -6 -T0 -c $x/vicine.jsonl > uscita/$x.jsonl.xz; done
(cd uscita && md5sum * > MD5)
log "TUTTO FINITO"; touch $D/FINE
