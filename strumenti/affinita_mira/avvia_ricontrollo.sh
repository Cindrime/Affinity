#!/bin/bash
# Passaggio automatico di Mira sulle affinità (14/12/2026) su un pod RunPod di lavoro (nome «lavoro-…»).
# Come avvia_pod.sh: llama.cpp + Mira base (Qwen4-35B-A3B Q4_K_M) su 127.0.0.1:8099, poi mira_ricontrollo.py.
# Uso: nohup bash avvia_ricontrollo.sh > /workspace/ricontrollo/log/avvio.txt 2>&1 &
set -u
D=/workspace/ricontrollo; mkdir -p $D/log $D/modello $D/dati $D/out; cd $D
RAMO=https://raw.githubusercontent.com/Cindrime/Affinity/${RAMO_GIT:-claude/project-thread-5anu1x}/strumenti/affinita_mira
curl -fsSL -o mira_ricontrollo.py "$RAMO/mira_ricontrollo.py"
for f in verifica_tutte.json.gz buchi_it.json.gz estere.json.gz coppie_estere.json.gz giudicate.json.gz tradotte.json; do
  curl -fsSL -o dati/$f "$RAMO/ricontrollo/$f"; done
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
nohup llama.cpp/build/bin/llama-server -m modello/Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf -ngl 999 \
  --host 127.0.0.1 --port 8099 -c 40960 --parallel 10 -fa on --jinja > log/llama.txt 2>&1 &
for i in $(seq 1 120); do curl -fs 127.0.0.1:8099/health >/dev/null && break; sleep 5; done
curl -fs 127.0.0.1:8099/health || { echo "LLAMA NON PARTE"; tail -20 log/llama.txt; exit 1; }
date > log/PRONTA
python3 mira_ricontrollo.py dati out http://127.0.0.1:8099/v1/chat/completions 10 > log/calcolo.txt 2>&1
date > log/FINE
