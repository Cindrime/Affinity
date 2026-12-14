#!/bin/bash
# Prova affinità su una scheda nuova (B300 o altra), SOLO col sì di Andrei e DOPO il test dell'addestramento.
# Uso sul pod: bash avvia_prova.sh PREZZO_ORA NOME_SCHEDA [PAR]   (log in /workspace/prova_b300/log.txt)
# Stesse impostazioni dell'H200 del 14/12: vLLM 0.35.0rc1 nightly, Qwen/Qwen4-35B-A3B-FP8, MTP 3 token, contesto 8192.
# Se sulla scheda gira altro (es. addestramento), lanciarla SOLO dopo: la prova usa il 90% della memoria della GPU.
set -u; P=${1:?prezzo}; N=${2:?nome}; PAR=${3:-128}; D=/workspace/prova_b300; L=$D/log.txt; mkdir -p $D; cd $D
B=https://raw.githubusercontent.com/Cindrime/Affinity/claude/project-thread-5anu1x/strumenti/affinita_mira/prova_b300
for f in lotti_b300.jsonl.gz prova_b300.py rapporto_b300.py; do curl -fsSL -o $f $B/$f || { echo "FALLITO $f" >> $L; exit 1; }; done
echo "inizio $(date -u +%s)" >> $L
# vLLM: 0.35.0rc1.dev984 o successiva (nightly), che ha Qwen4Moe (la 0.35.0 stabile NON lo ha). Se sul pod c'è già (/root/vv) e il modello
# FP8 è già in /root/m8, si usano senza riscaricare nulla.
VV=${VLLM_ENV:-/root/vv}; M=${MODELLO_DIR:-/root/m8}; VERS="vllm>=0.35.0rc1.dev984,<0.35.0rc2"
if [ -x $VV/bin/vllm ]; then . $VV/bin/activate; echo "vllm già presente $VV $(vllm --version 2>/dev/null)" >> $L
else
  pip install -q uv 2>/dev/null; uv venv -p 3.12 $D/venv >> $L 2>&1; . $D/venv/bin/activate
  uv pip install --pre "$VERS" --torch-backend=auto --extra-index-url https://wheels.vllm.ai/nightly --index-strategy unsafe-best-match > $D/pip.log 2>&1
  echo "vllm installato $? $(vllm --version 2>/dev/null) $(date -u +%s)" >> $L
fi
python3 -c "import vllm,sys,re; v=vllm.__version__; print('versione vllm',v); m=re.match(r'0\.35\.0rc1\.dev(\d+)',v); sys.exit(0 if m and int(m.group(1))>=984 else 1)" >> $L 2>&1 || { echo "VERSIONE VLLM SBAGLIATA: serve $VERS" >> $L; exit 1; }
if [ ! -f $M/config.json ]; then
  M=/dev/shm/qwen4fp8; mkdir -p $M
  uv pip install -q "huggingface_hub[hf_xet]" && hf download Qwen/Qwen4-35B-A3B-FP8 --local-dir $M > $D/hf.log 2>&1; echo "modello scaricato $? $(date -u +%s)" >> $L
else echo "modello già presente $M" >> $L; fi
nohup vllm serve $M --served-model-name mira-base --trust-remote-code --enable-prefix-caching \
  --max-model-len 8192 --gpu-memory-utilization 0.90 --host 127.0.0.1 --port 8200 \
  --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}' > $D/vllm.log 2>&1 &
for i in $(seq 1 360); do curl -fs 127.0.0.1:8200/health >/dev/null && break; sleep 5; done
curl -fs 127.0.0.1:8200/health >/dev/null || { echo "VLLM NON PARTE $(date -u +%s)" >> $L; tail -40 $D/vllm.log >> $L; exit 1; }
echo "vllm pronto $(date -u +%s)" >> $L
python3 prova_b300.py lotti_b300.jsonl.gz uscita.jsonl http://127.0.0.1:8200/v1/chat/completions $PAR > calcolo.txt 2>&1
python3 rapporto_b300.py lotti_b300.jsonl.gz uscita.jsonl $P $N > rapporto.txt 2>&1
nvidia-smi --query-gpu=name,memory.used,memory.total --format=csv >> rapporto.txt
echo "PROVA FINITA $(date -u +%s)" >> $L
