#!/bin/bash
# Secondo giro «più parole» (19/12/2026, Andrei: credito ricaricato, «sfruttare al meglio tutto il budget», «no sprechi»).
# Sul pod di lavoro (nome «lavoro-…», B300, vLLM FP8):  bash avvia2.sh SCADENZA_EPOCH [PAR=256] [MAX=30000]
# SCADENZA = dopo quell'ora non parte più nessun lotto (tetto di spesa). Fasi:
#   0. codice e dati dalla repo (ALLUSIVE_RAW = url raw al commit giusto); mentre vLLM si carica, espandi.py scrive l'elenco
#      completo (parole di testa + tutto il vocabolario ancora da mandare, dalla più usata, fino a MAX per soluzione)
#   1. vLLM FP8 con le correzioni per B300 del 18/12 (MoE triton, nvcc CUDA 13 del venv, libcudart/stubs)
#   2. zeri.json.gz: parole vicine o forti in un'altra lingua ma senza punteggio (tuono/pioggia), Mira dà un numero a ognuna
#   3. mancanti.json: parole sconosciute rimaste → vere? equivalente?
#   4. elenco_piu.json.gz a fasce di 3000 parole per soluzione, finché c'è tempo
#   5. controllo (controlla.py) e archivi con md5 in uscita/. Intanto blocchi.sh salva l'uscita a pezzi ogni 10 minuti.
set -u; SCAD=${1:?scadenza epoch}; PAR=${2:-256}; MAX=${3:-30000}; PO=${PORTA:-8200}; D=${PIU_DIR:-/workspace/piu2}; L=$D/log.txt
mkdir -p $D/codice $D/dati $D/uscita $D/blocchi; cd $D
RAW=${ALLUSIVE_RAW:?url raw della repo al commit giusto}; PP=$RAW/strumenti/affinita_mira/piu_parole
log() { echo "$1 $(date -u +%FT%TZ)" >> $L; }
log "inizio scadenza=$(date -u -d @$SCAD +%T) par=$PAR max=$MAX"
for f in mira_tutte.py mira_parole.py; do curl -fsSL -o codice/$f $RAW/strumenti/affinita_mira/$f || { log "FALLITO $f"; exit 1; }; done
for f in controlla.py espandi.py blocchi.sh; do curl -fsSL -o codice/$f $PP/$f || { log "FALLITO $f"; exit 1; }; done
for f in elenco_testa.json.gz zeri.json.gz mancanti.json soluzioni.json coda_it.npy coda_en.npy coda_es.npy coda_pt.npy coda_fr.npy coda_de.npy; do
  [ -s dati/$f ] || curl -fsSL -o dati/$f $PP/dati2/$f || { log "FALLITO $f"; exit 1; }; done
echo '{}' | gzip > dati/rigiudica.json.gz
[ -s dati/vocabolario-it.txt ] || curl -fsSL -o dati/vocabolario-it.txt $RAW/apps/gioco/assets/dati/vocabolario.txt || { log "FALLITO voc it"; exit 1; }
[ -s dati/vettori-it.bin ] || curl -fsSL -o dati/vettori-it.bin $RAW/apps/gioco/assets/dati/vettori.bin || { log "FALLITO vett it"; exit 1; }
for l in en es pt fr de; do
  [ -s dati/vocabolario-$l.txt ] || curl -fsSL -o dati/vocabolario-$l.txt $RAW/data/motore/$l/vocabolario.txt || { log "FALLITO voc $l"; exit 1; }
  [ -s dati/vettori-$l.bin ] || curl -fsSL -o dati/vettori-$l.bin $RAW/data/motore/$l/vettori.bin || { log "FALLITO vett $l"; exit 1; }; done
(cd dati && md5sum * >> $L)
# elenco completo in parallelo al caricamento di vLLM (solo CPU)
if [ ! -s dati/elenco_piu.json.gz ]; then
  ( python3 -c "import numpy" 2>/dev/null || pip install -q numpy; python3 codice/espandi.py dati $MAX > espandi.txt 2>&1 && log "elenco pronto: $(tail -1 espandi.txt)" || log "ESPANDI FALLITO" ) &
  ESP=$!
fi
# ---- 1. vLLM
URL=http://127.0.0.1:$PO/v1/chat/completions; VE=$D/venv; C=$VE/lib/python3.12/site-packages/nvidia/cu13
if ! curl -fs 127.0.0.1:$PO/health >/dev/null; then
  pip install -q uv 2>/dev/null; [ -x $VE/bin/python ] || uv venv -p 3.12 $VE >> $L 2>&1; . $VE/bin/activate
  M=/dev/shm/qwen4fp8; mkdir -p $M
  [ -f $M/config.json ] || ( uv pip install -q "huggingface_hub[hf_xet]" && hf download Qwen/Qwen4-35B-A3B-FP8 --local-dir $M > $D/hf.log 2>&1; echo "HF_FINE $?" >> $D/hf.log ) &
  if ! python -c "import vllm" 2>/dev/null; then
    # la versione che ha funzionato sulla B300 il 18/12, poi l'ultima notturna
    for V in "vllm==0.36.0rc1.dev395" "vllm>=0.36.0rc1.dev395,<0.37" "vllm"; do
      uv pip install --pre "$V" --torch-backend=auto --extra-index-url https://wheels.vllm.ai/nightly --index-strategy unsafe-best-match >> $D/pip.log 2>&1 \
        && python -c "import vllm" 2>/dev/null && { log "vllm installato: $(python -c 'import vllm;print(vllm.__version__)')"; break; }
      log "vllm $V non installato"
    done
  fi
  # B300 (sm_103): il nvcc di sistema (CUDA 12.8) non compila per compute_103a → nvcc CUDA 13 nel venv
  [ -x $C/bin/nvcc ] || uv pip install "nvidia-cuda-nvcc>=13,<14" "nvidia-cuda-runtime>=13,<14" "nvidia-cuda-cccl>=13,<14" >> $D/nvcc_pip.log 2>&1
  [ -e $C/lib/libcudart.so ] || ln -sf libcudart.so.13 $C/lib/libcudart.so
  [ -e $C/lib64 ] || ln -s lib $C/lib64
  mkdir -p $C/lib/stubs; [ -e $C/lib/stubs/libcuda.so ] || ln -sf /usr/local/cuda/lib64/stubs/libcuda.so $C/lib/stubs/libcuda.so
  log "nvcc: $($C/bin/nvcc --version 2>&1 | tail -1)"
  wait $(jobs -p | grep -v "^${ESP:-x}$") 2>/dev/null
  grep -q "HF_FINE 0" $D/hf.log 2>/dev/null || [ -f $M/model.safetensors.index.json ] || { log "MODELLO NON SCARICATO"; tail -20 $D/hf.log >> $L; exit 1; }
  log "modello e vllm pronti"
  cat > $D/vllm_avvio.sh <<V
. $VE/bin/activate
export CUDA_HOME=$C PATH=$C/bin:\$PATH VLLM_USE_FLASHINFER_SAMPLER=0
cd $D
exec vllm serve $M --served-model-name mira-base --trust-remote-code --enable-prefix-caching --max-model-len 8192 --max-num-seqs $PAR --gpu-memory-utilization 0.90 --host 127.0.0.1 --port $PO --moe-backend triton --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}'
V
  nohup bash $D/vllm_avvio.sh > $D/vllm.log 2>&1 &
  for i in $(seq 1 360); do curl -fs 127.0.0.1:$PO/health >/dev/null && break; sleep 5; done
  curl -fs 127.0.0.1:$PO/health >/dev/null || { log "VLLM NON PARTE"; tail -40 $D/vllm.log >> $L; exit 1; }
  deactivate 2>/dev/null || true
fi
log "vllm pronto"
nohup bash codice/blocchi.sh $D > /dev/null 2>&1 &
fase() { # nome uscita env...
  local n=$1 o=$2; shift 2
  for giro in 1 2 3; do
    [ $(date +%s) -ge $SCAD ] && { log "$n: scadenza raggiunta"; return; }
    env "$@" SCADENZA=$SCAD python3 codice/mira_tutte.py dati $o $URL $PAR >> $D/$n.txt 2>&1
    [ -f $o/FINE_TUTTE ] && { log "$n finita (giro $giro): $(wc -l < $o/vicine.jsonl) lotti"; return; }
    [ -f $o/SCADUTO ] && { log "$n fermata dalla scadenza: $(wc -l < $o/vicine.jsonl) lotti"; return; }
  done; log "$n: non finita dopo 3 giri"; }
fase zeri out_zeri ELENCO=zeri.json.gz PROMPT=tutte PAROLE=1 LOTTO=50 FASCIA=100000 MODELLO=fp8
if [ $(date +%s) -lt $SCAD ] && [ ! -f out_nuove/FINE ]; then
  python3 codice/mira_parole.py vicine dati/mancanti.json out_nuove $URL 64 >> $D/nuove.txt 2>&1 && touch out_nuove/FINE
  log "parole nuove: $(wc -l < out_nuove/vicine.jsonl 2>/dev/null) righe"
fi
[ -n "${ESP:-}" ] && wait $ESP
[ -s dati/elenco_piu.json.gz ] || { log "ELENCO MANCANTE"; exit 1; }
fase piu out_piu ELENCO=elenco_piu.json.gz LOTTO=150 FASCIA=3000 MODELLO=fp8
# ---- 5. controllo e archivi
touch $D/STOP_BLOCCHI; sleep 2
FASCIA_PIU=3000 python3 codice/controlla.py dati out_rig out_piu out_nuove out_zeri > uscita/controllo.json 2>> $L; cat uscita/controllo.json >> $L
for x in out_zeri out_piu out_nuove; do [ -s $x/vicine.jsonl ] && xz -6 -T0 -c $x/vicine.jsonl > uscita/$x.jsonl.xz; done
cp dati/espandi.json uscita/ 2>/dev/null; (cd dati && md5sum elenco_piu.json.gz > ../uscita/elenco.md5)
(cd uscita && md5sum * > MD5)
log "TUTTO FINITO"; touch $D/FINE
