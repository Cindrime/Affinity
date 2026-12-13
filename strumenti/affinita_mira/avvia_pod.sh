#!/bin/bash
# Mette in piedi Mira base (Qwen4-35B-A3B Q4_K_M, senza adattatore) su un pod RunPod temporaneo e lancia
# il calcolo delle affinità. Pod: immagine runpod/pytorch (ha nvcc e /start.sh), GPU 48 GB (A40/A6000, sm86).
# TRAPPOLE (strumenti/affinita_mira/LEGGIMI.md): il Worker di Surrexi «adotta» i pod RUNNING non suoi e
# cambia il comando in avvio.sh e RIAVVIA il pod una volta (disco del container svuotato): lanciare questo
# script solo DOPO quel riavvio. Poi chiudere avvio.sh per pid (mai pkill -f, e mai il pid 1 / la bash -c
# del comando, che contengono anch'essi «avvio.sh»).
# Uso: bash avvia_pod.sh   (tutto in /workspace/affinita_mira, registro in /workspace/affinita_mira/log/)
set -u
D=/workspace/affinita_mira; mkdir -p $D/log $D/modello; cd $D
RAMO=https://raw.githubusercontent.com/Cindrime/Affinity/claude/project-thread-sxgv6z/strumenti/affinita_mira
for f in mira_catalogo.py candidati_catalogo.json; do curl -fsSL -o $f "$RAMO/$f"; done
# 1. avvio.sh del Worker, se c'è: si chiude per pid
for p in $(ps -eo pid=,args= | awk '$2=="bash" && $3=="/tmp/avvio.sh" && NF==3 {print $1}'); do
  for f in $(ps -o pid= --ppid "$p"); do pkill -P "$f" 2>/dev/null; kill "$f" 2>/dev/null; done; kill "$p" 2>/dev/null
done
# 2. llama.cpp con CUDA (circa 10 minuti) e modello (circa 33 GB) in parallelo
( [ -x llama.cpp/build/bin/llama-server ] || {
    git clone -q --depth 1 https://github.com/ggml-org/llama.cpp &&
    cmake -S llama.cpp -B llama.cpp/build -DGGML_CUDA=ON -DCMAKE_CUDA_ARCHITECTURES=86 -DLLAMA_CURL=OFF >/dev/null &&
    cmake --build llama.cpp/build -j10 --target llama-server >/dev/null; } ) > log/compila.txt 2>&1 &
C=$!
M=https://huggingface.co/ggml-org/Qwen4-35B-A3B-GGUF/resolve/main
for n in 1 2 3; do
  f=Qwen4-35B-A3B-Q4_K_M-0000$n-of-00003.gguf
  [ -s modello/$f.ok ] || { curl -fsSL -C - -o modello/$f "$M/$f" && echo ok > modello/$f.ok; }
done > log/scarica.txt 2>&1
wait $C
[ -x llama.cpp/build/bin/llama-server ] || { echo "COMPILAZIONE FALLITA"; exit 1; }
# 3. Mira base: 8 posti, 4096 token a posto
nohup llama.cpp/build/bin/llama-server -m modello/Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf -ngl 999 \
  --host 127.0.0.1 --port 8099 -c 32768 --parallel 8 -fa on --jinja > log/llama.txt 2>&1 &
for i in $(seq 1 120); do curl -fs 127.0.0.1:8099/health >/dev/null && break; sleep 5; done
curl -fs 127.0.0.1:8099/health || { echo "LLAMA NON PARTE"; tail -20 log/llama.txt; exit 1; }
date > log/PRONTA
# 4. calcolo (riprende da dove si era fermato)
python3 mira_catalogo.py candidati_catalogo.json out http://127.0.0.1:8099/v1/chat/completions 8 > log/calcolo.txt 2>&1
date > log/FINE
