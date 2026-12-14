#!/bin/bash
# Servizio della produzione di enigmi di Mira sul pod (14/12/2026, richiesta di Andrei: deve vivere dentro Mira,
# senza nessuna sessione di Claude). Gira da solo e rimette in piedi quello che manca, ogni 30 secondi:
#   - llama-server di Mira per gli enigmi (porta 8098): lo AVVIA solo se non c'è (dopo un riavvio del pod), mai lo riavvia;
#   - episodi_mira.py --servizio: episodi Detective (interruttore funzioni.episodi_mira, regola casi.tetto_coda);
#   - crea_ora_mira.py: ascolta il pannello (Crea enigmi ora, Pausa/Riprendi, interruttore v3, tetto della coda)
#     e lancia enigmi_v3.py / enigmi_v2.py; se si ferma lo rilancia.
# All'avvio e ogni ora riscarica da GitHub (main) i programmi e enigmi_v3_config.json: chi cambia il codice o il prompt
# su main cambia la produzione senza toccare il pod (crea_ora_mira.py nuovo vale dal suo prossimo riavvio).
#
# Avvio (una volta; un secondo avvio esce subito grazie al lucchetto):
#   setsid -f bash /workspace/enigmi_mira/mira_enigmi_servizio.sh
# Log: /workspace/enigmi_mira/servizio.log (servizio), ascolto.log (pannello e lotti), lavoro/*.log (ogni parola),
#      scarti_v3.jsonl (perché un enigma è scartato), enigmi_v3.jsonl (enigmi mandati in «Da approvare»).

DIR=${MIRA_ENIGMI_DIR:-/workspace/enigmi_mira}
RAMO=${MIRA_RAMO:-main}
FONTE=https://raw.githubusercontent.com/Cindrime/Affinity/$RAMO/strumenti/mira
LLAMA_DIR=${MIRA_LLAMA_DIR:-/workspace/affinita_mira}
LLAMA_ARGS=${MIRA_LLAMA_ARGS:-"-m modello/Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf -ngl 999 --host 127.0.0.1 --port 8098 -c 49152 --parallel 3 -fa on --jinja"}

cd "$DIR" || exit 1
# il lucchetto resta solo a questo processo: i figli (Mira, crea_ora, sleep) lo chiudono con 9>&-
exec 9>"$DIR/.servizio.lock"
flock -n 9 || exit 0
log() { echo "$(date '+%F %T') $*" >> "$DIR/servizio.log"; }

aggiorna() {
  for f in crea_ora_mira.py enigmi_v2.py enigmi_v3.py enigmi_v3_config.json episodi_mira.py episodi_config.json mira_enigmi_servizio.sh; do
    curl -fsSL -m 60 -o "$f.nuovo" "$FONTE/$f?t=$(date +%s)" 9>&- || { rm -f "$f.nuovo"; continue; }
    case $f in
      *.py) python3 -m py_compile "$f.nuovo" 2>/dev/null ;;
      *.json) python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$f.nuovo" 2>/dev/null ;;
      *.sh) bash -n "$f.nuovo" ;;
    esac || { rm -f "$f.nuovo"; log "scartato $f da GitHub: non valido"; continue; }
    if ! cmp -s "$f.nuovo" "$f"; then mv "$f.nuovo" "$f"; log "aggiornato $f da GitHub ($RAMO)"; else rm -f "$f.nuovo"; fi
  done
  [ -f parole_nuove.json ] || curl -fsSL -m 60 -o parole_nuove.json \
    "https://raw.githubusercontent.com/Cindrime/Affinity/main/strumenti/enigmi_nuovi/parole_nuove.json"
}

llama_vivo() { ps -eo args | grep -v grep | grep -q -- "llama-server .*--port 8098"; }
ascolto_vivo() { ps -eo args | awk '$1=="python3" && $2=="crea_ora_mira.py"' | grep -q .; }
episodi_vivo() { ps -eo args | awk '$1=="python3" && $2=="episodi_mira.py" && $3=="--servizio"' | grep -q .; }

log "servizio avviato (pid $$)"
aggiorna
ultimo=$(date +%s)
while true; do
  if ! llama_vivo; then
    log "Mira (llama-server 8098) non c'è: la avvio"
    (cd "$LLAMA_DIR" && setsid -f sh -c "exec llama.cpp/build/bin/llama-server $LLAMA_ARGS >> $DIR/llama8098.log 2>&1" 9>&-)
    sleep 60 9>&-
  fi
  if ! ascolto_vivo; then
    log "crea_ora_mira.py non c'è: lo avvio"
    setsid -f sh -c "cd $DIR && exec python3 crea_ora_mira.py >> ascolto.log 2>&1" 9>&-
  fi
  if ! episodi_vivo; then
    log "episodi_mira.py non c'è: lo avvio (episodi Detective, interruttore funzioni.episodi_mira)"
    setsid -f sh -c "cd $DIR && exec python3 episodi_mira.py --servizio >> episodi.log 2>&1" 9>&-
  fi
  if [ $(( $(date +%s) - ultimo )) -ge 3600 ]; then aggiorna; ultimo=$(date +%s); fi
  sleep 30 9>&-
done
