#!/bin/bash
# Misura (14/12/2026, richiesta di Andrei): quante coppie al minuto fa Mira su un pod con 1, 2, 3 e 4 copie insieme
# (24 posti ciascuna), con lo stesso prompt e lo stesso lavoro vero di mira_tutte.py (lotti presi dalla fine della fascia
# 0-600, così non si sovrappongono alla A40 che va dall'inizio; le righe si uniscono poi a vicine.jsonl).
# Uso: nohup bash misura_copie.sh > /workspace/ricontrollo/log/misura.txt 2>&1 &   (ARCH=90 per H100/H200)
set -u
D=/workspace/ricontrollo; mkdir -p $D/log $D/modello $D/dati $D/out; cd $D
RAMO=https://raw.githubusercontent.com/Cindrime/Affinity/${RAMO_GIT:-claude/project-thread-5anu1x}/strumenti/affinita_mira
curl -fsSL -o mira_tutte.py "$RAMO/mira_tutte.py"
for f in elenco_base.json.gz soluzioni.json vocabolario-it.txt vocabolario-en.txt vocabolario-es.txt vocabolario-pt.txt vocabolario-fr.txt vocabolario-de.txt; do
  curl -fsSL -o dati/$f "$RAMO/ricontrollo/$f"; done
curl -fsSL "$RAMO/ricontrollo/genera.jsonl.gz" | gunzip > out/genera.jsonl
( [ -x llama.cpp/build/bin/llama-server ] || {
    git clone -q --depth 1 https://github.com/ggml-org/llama.cpp &&
    cmake -S llama.cpp -B llama.cpp/build -DGGML_CUDA=ON -DCMAKE_CUDA_ARCHITECTURES=${ARCH:-90} -DLLAMA_CURL=OFF >/dev/null &&
    cmake --build llama.cpp/build -j$(nproc) --target llama-server >/dev/null; } ) > log/compila.txt 2>&1 &
C=$!
M=https://huggingface.co/ggml-org/Qwen4-35B-A3B-GGUF/resolve/main
for n in 1 2 3; do
  f=Qwen4-35B-A3B-Q4_K_M-0000$n-of-00003.gguf
  [ -s modello/$f.ok ] || { curl -fsSL -C - -o modello/$f "$M/$f" && echo ok > modello/$f.ok; }
done > log/scarica.txt 2>&1
wait $C
[ -x llama.cpp/build/bin/llama-server ] || { echo "COMPILAZIONE FALLITA"; exit 1; }
date -u > log/PRONTA
for N in ${COPIE:-1 2 3 4}; do
  P=(); U=""
  for k in $(seq 1 $N); do
    porta=$((8100+k))
    llama.cpp/build/bin/llama-server -m modello/Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf -ngl 999 --host 127.0.0.1 \
      --port $porta -c 98304 --parallel 24 -fa on --jinja > log/llama_${N}_$k.txt 2>&1 &
    P+=($!); U="$U,http://127.0.0.1:$porta/v1/chat/completions"
  done
  for k in $(seq 1 $N); do until curl -fs 127.0.0.1:$((8100+k))/health >/dev/null; do sleep 3; done; done
  echo "copie $N pronte $(date -u +%s)"
  ( while sleep 5; do echo "$(date -u +%s) $(nvidia-smi --query-gpu=utilization.gpu,memory.used,power.draw --format=csv,noheader,nounits) | $(grep '^cpu[0-9]' /proc/stat | awk '{printf "%s:%d:%d ", $1, $2+$3+$4, $5}')"; done ) > log/monitor_$N.txt &
  MON=$!
  inizio=$(date -u +%s)
  URLS=${U#,} DURATA=${DURATA:-660} ORDINE=inverso GENERA=1 ELENCO=elenco_base.json.gz FASCIA=600 \
    python3 mira_tutte.py dati out http://127.0.0.1:8101/v1/chat/completions $((24*N)) > log/calcolo_$N.txt 2>&1
  echo "copie $N fine $inizio $(date -u +%s)"
  kill $MON; kill ${P[@]}; wait ${P[@]} 2>/dev/null
done
date -u > log/MISURA_FINE
