#!/bin/bash
# Prova affinità su una scheda nuova (B300 o altra), SOLO col sì di Andrei e DOPO il test dell'addestramento.
# Uso sul pod: bash avvia_prova.sh PREZZO_ORA NOME_SCHEDA [PAR]   (log in /workspace/prova_b300/log.txt)
# Stesse impostazioni dell'H200 del 14/12: vLLM nightly, Qwen/Qwen4-35B-A3B-FP8 in /dev/shm, MTP 3 token, contesto 8192.
set -u; P=${1:?prezzo}; N=${2:?nome}; PAR=${3:-128}; D=/workspace/prova_b300; L=$D/log.txt; mkdir -p $D; cd $D
B=https://raw.githubusercontent.com/Cindrime/Affinity/claude/project-thread-5anu1x/strumenti/affinita_mira/prova_b300
for f in lotti_b300.jsonl.gz prova_b300.py rapporto_b300.py; do curl -fsSL -o $f $B/$f || { echo "FALLITO $f" >> $L; exit 1; }; done
echo "inizio $(date -u +%s)" >> $L
pip install -q uv 2>/dev/null; uv venv -p 3.12 $D/venv >> $L 2>&1; . $D/venv/bin/activate
mkdir -p /dev/shm/qwen4fp8
( uv pip install -q "huggingface_hub[hf_xet]" && hf download Qwen/Qwen4-35B-A3B-FP8 --local-dir /dev/shm/qwen4fp8 > $D/hf.log 2>&1; echo "modello $? $(date -u +%s)" >> $L ) &
uv pip install -U --pre vllm --torch-backend=auto --extra-index-url https://wheels.vllm.ai/nightly --index-strategy unsafe-best-match > $D/pip.log 2>&1; echo "vllm $? $(date -u +%s)" >> $L
wait
nohup vllm serve /dev/shm/qwen4fp8 --served-model-name mira-base --trust-remote-code --enable-prefix-caching \
  --max-model-len 8192 --gpu-memory-utilization 0.90 --host 127.0.0.1 --port 8200 \
  --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}' > $D/vllm.log 2>&1 &
for i in $(seq 1 360); do curl -fs 127.0.0.1:8200/health >/dev/null && break; sleep 5; done
curl -fs 127.0.0.1:8200/health >/dev/null || { echo "VLLM NON PARTE $(date -u +%s)" >> $L; tail -40 $D/vllm.log >> $L; exit 1; }
echo "vllm pronto $(date -u +%s)" >> $L
python3 prova_b300.py lotti_b300.jsonl.gz uscita.jsonl http://127.0.0.1:8200/v1/chat/completions $PAR > calcolo.txt 2>&1
python3 rapporto_b300.py lotti_b300.jsonl.gz uscita.jsonl $P $N > rapporto.txt 2>&1
nvidia-smi --query-gpu=name,memory.used,memory.total --format=csv >> rapporto.txt
echo "PROVA FINITA $(date -u +%s)" >> $L
