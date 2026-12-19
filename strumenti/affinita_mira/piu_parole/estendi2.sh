#!/bin/bash
# Se Mira finisce l'elenco prima della scadenza (19/12: «se mira finisce prima aggiungere altro»): allunga l'elenco a MAX2
# parole per soluzione (stesse prime parole: i lotti fatti non si rifanno) e continua fino alla scadenza, poi rifà controllo e archivi.
# Uso sul pod, lanciato insieme ad avvia2.sh: bash estendi2.sh SCADENZA_EPOCH MAX2 [PAR=256] [PORTA=8200]
set -u; SCAD=$1; MAX2=$2; PAR=${3:-256}; PO=${4:-8200}; D=${PIU_DIR:-/workspace/piu2}; L=$D/log.txt; cd $D
log() { echo "$1 $(date -u +%FT%TZ)" >> $L; }
mkdir -p dati_ext; for f in dati/*; do b=$(basename $f); case $b in elenco_piu.json.gz|espandi.json) ;; *) ln -sf ../dati/$b dati_ext/$b;; esac; done
python3 codice/espandi.py dati_ext $MAX2 > espandi_ext.txt 2>&1 && log "elenco esteso pronto: $(tail -1 espandi_ext.txt)" || { log "ESTESO FALLITO"; exit 1; }
while [ ! -f FINE ]; do sleep 20; done
[ $(date +%s) -lt $((SCAD - 300)) ] || { log "estensione non serve (scadenza vicina)"; exit 0; }
[ -f out_piu/FINE_TUTTE ] || { log "estensione non serve (elenco non finito)"; exit 0; }
log "Mira ha finito prima: continuo con l'elenco esteso a $MAX2"
mv dati/elenco_piu.json.gz dati/elenco_piu_30000.json.gz; cp dati_ext/elenco_piu.json.gz dati/elenco_piu.json.gz; rm -f FINE out_piu/FINE_TUTTE
# il salvataggio a blocchi di prima si chiude da solo (STOP_BLOCCHI): quando non gira più, ne parte uno nuovo
( while pgrep -f "codice/blocchi.sh" > /dev/null; do sleep 10; done; rm -f STOP_BLOCCHI; exec bash codice/blocchi.sh $D ) > /dev/null 2>&1 &
ELENCO=elenco_piu.json.gz LOTTO=150 FASCIA=3000 MODELLO=fp8 SCADENZA=$SCAD python3 codice/mira_tutte.py dati out_piu http://127.0.0.1:$PO/v1/chat/completions $PAR >> $D/piu.txt 2>&1
log "estensione finita: $(wc -l < out_piu/vicine.jsonl) lotti"
touch STOP_BLOCCHI; sleep 2  # (i blocchi restano un salvataggio di sicurezza: l'archivio finale li contiene tutti)
FASCIA_PIU=3000 python3 codice/controlla.py dati out_rig out_piu out_nuove out_zeri > uscita/controllo.json 2>> $L; cat uscita/controllo.json >> $L
for x in out_zeri out_piu out_nuove; do [ -s $x/vicine.jsonl ] && xz -6 -T0 -c $x/vicine.jsonl > uscita/$x.jsonl.xz; done
cp dati_ext/espandi.json uscita/; (cd dati && md5sum elenco_piu.json.gz > ../uscita/elenco.md5)
(cd uscita && rm -f MD5 && md5sum * > MD5)
log "TUTTO FINITO (con estensione)"; touch FINE
