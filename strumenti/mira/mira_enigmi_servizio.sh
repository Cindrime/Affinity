#!/bin/bash
# Servizio della produzione di enigmi di Mira sul pod (14/12/2026, richiesta di Andrei: deve vivere dentro Mira,
# senza nessuna sessione di Claude). Gira da solo e rimette in piedi quello che manca, ogni 30 secondi:
#   - llama-server di Mira per gli enigmi (porta 8098): lo AVVIA solo se non c'è (dopo un riavvio del pod), mai lo riavvia;
#   - episodi_mira.py --servizio: episodi Detective (interruttore funzioni.episodi_mira, regola casi.tetto_coda);
#   - chat di Mira nell'app (14/12/2026): llama-server 8086 (1 posto, 16k, solo chat) e gateway uvicorn sulla
#     porta 8000 (file da aehtra.cindrime.eu/bootstrap-duale/v1 in /workspace/mira_chat); li AVVIA solo se mancano.
#     Si spegne con MIRA_CHAT=0. Log: llama8086.log, chat8000.log;
#   - concetti.py e concetti_15000.json: catalogo dei concetti, Mira prende i prossimi liberi dal lotto 1;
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
CHAT_ARGS=${MIRA_CHAT_ARGS:-"-m modello/Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf -ngl 999 --host 127.0.0.1 --port 8086 --alias Qwen4-35B-A3B -c 16384 --parallel 1 -t 6 -fa on --jinja"}
CHAT_DIR=${MIRA_CHAT_DIR:-/workspace/mira_chat}

cd "$DIR" || exit 1
# il lucchetto resta solo a questo processo: i figli (Mira, crea_ora, sleep) lo chiudono con 9>&-
exec 9>"$DIR/.servizio.lock"
flock -n 9 || exit 0
log() { echo "$(date '+%F %T') $*" >> "$DIR/servizio.log"; }

aggiorna() {
  for f in concetti.py crea_ora_mira.py enigmi_v2.py enigmi_v3.py enigmi_v3_config.json episodi_mira.py episodi_config.json mira_enigmi_servizio.sh; do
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
  # catalogo dei 15.000 concetti (6 MB): una volta al giorno
  if [ -z "$(find concetti_15000.json -mmin -1440 2>/dev/null)" ]; then
    if curl -fsSL -m 180 -o concetti.nuovo "${FONTE%/mira}/enigmi_nuovi/concetti_15000.json" 9>&- &&
       python3 -c 'import json,sys; assert json.load(open(sys.argv[1]))["parole"]' concetti.nuovo 2>/dev/null; then
      mv concetti.nuovo concetti_15000.json; log "catalogo dei concetti scaricato da GitHub ($RAMO)"
    else rm -f concetti.nuovo; log "catalogo dei concetti non scaricato: resta quello di prima, se c'è"; fi
  fi
}

llama_vivo() { ps -eo args | grep -v grep | grep -q -- "llama-server .*--port 8098"; }
ascolto_vivo() { ps -eo args | awk '$1=="python3" && $2=="crea_ora_mira.py"' | grep -q .; }
chat_llama_vivo() { ps -eo args | grep -v grep | grep -q -- "llama-server .*--port 8086"; }
gateway_vivo() { curl -fs -m 5 -o /dev/null http://127.0.0.1:8000/v1/surrexi2/gateway 9>&-; }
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
  if [ "${MIRA_CHAT:-1}" = 1 ] && llama_vivo && ! chat_llama_vivo; then
    log "Mira della chat (llama-server 8086) non c'è: la avvio"
    (cd "$LLAMA_DIR" && setsid -f sh -c "exec llama.cpp/build/bin/llama-server $CHAT_ARGS >> $DIR/llama8086.log 2>&1" 9>&-)
    sleep 60 9>&-
  fi
  if [ "${MIRA_CHAT:-1}" = 1 ] && ! gateway_vivo; then
    log "gateway della chat (porta 8000) non risponde: lo avvio"
    mkdir -p "$CHAT_DIR"
    for f in aehtra_server.py aehtra_adattatore.py surrexi2_proxy_vision.py surrexi2_calcolo.py; do
      curl -fsSL -m 60 -o "$CHAT_DIR/$f.nuovo" "https://aehtra.cindrime.eu/bootstrap-duale/v1/$f" 9>&- &&
        python3 -m py_compile "$CHAT_DIR/$f.nuovo" 2>/dev/null && mv "$CHAT_DIR/$f.nuovo" "$CHAT_DIR/$f"
      rm -f "$CHAT_DIR/$f.nuovo"
    done
    if ! ss -ltn 2>/dev/null | grep -q ':8000 '; then
      (cd "$CHAT_DIR" && AEHTRA_SENZA_MODELLO=1 SURREXI_DUALE=1 SURREXI_MODELLI=mira SURREXI_PROFILO=normale SURREXI_SCHEDA_GRANDE=0 \
        setsid -f sh -c "exec python3 -m uvicorn aehtra_server:app --host 0.0.0.0 --port 8000 >> $DIR/chat8000.log 2>&1" 9>&-)
    else log "la porta 8000 è occupata da un altro processo: non avvio il gateway"; fi
  fi
  if ! ascolto_vivo; then
    log "crea_ora_mira.py non c'è: lo avvio"
    setsid -f sh -c "cd $DIR && exec python3 crea_ora_mira.py >> ascolto.log 2>&1" 9>&-
  fi
  # episodi fermi (14/12, Andrei: «lascia stare i detective finché non trovo un prompt decente»):
  # basta che esista il file $DIR/EPISODI_FERMI; si riaccendono cancellandolo
  if [ ! -f "$DIR/EPISODI_FERMI" ] && ! episodi_vivo; then
    log "episodi_mira.py non c'è: lo avvio (episodi Detective, interruttore funzioni.episodi_mira)"
    setsid -f sh -c "cd $DIR && exec python3 episodi_mira.py --servizio >> episodi.log 2>&1" 9>&-
  fi
  if [ $(( $(date +%s) - ultimo )) -ge 3600 ]; then aggiorna; ultimo=$(date +%s); fi
  sleep 30 9>&-
done
