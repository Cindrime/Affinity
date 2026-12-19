#!/bin/bash
# Salva l'uscita del giro «più parole» a pezzi mentre Mira lavora (19/12/2026: «salva a ogni blocco»): ogni 10 minuti le righe
# nuove di out_*/vicine.jsonl (solo righe intere) vanno in blocchi/<nome>_<n>.jsonl.xz con il suo md5 in blocchi/MD5.
# Si ferma quando esiste STOP_BLOCCHI (dopo un ultimo giro). Uso: bash blocchi.sh cartella
D=${1:?cartella}; cd $D; mkdir -p blocchi
giro() {
  for x in out_zeri out_piu; do
    f=$x/vicine.jsonl; [ -s $f ] || continue
    fatto=$(cat blocchi/$x.righe 2>/dev/null || echo 0); tot=$(wc -l < $f)
    [ "$tot" -gt "$fatto" ] || continue
    n=$(ls blocchi/${x}_*.jsonl.xz 2>/dev/null | wc -l); b=$(printf '%s_%03d' $x $n)
    head -n $tot $f | tail -n +$((fatto + 1)) | xz -6 -T4 > blocchi/$b.jsonl.xz.tmp && mv blocchi/$b.jsonl.xz.tmp blocchi/$b.jsonl.xz \
      && (cd blocchi && md5sum $b.jsonl.xz >> MD5) && echo "$tot" > blocchi/$x.righe && echo "$b $((fatto + 1))-$tot $(date -u +%T)" >> blocchi/elenco.txt
  done; }
while [ ! -f STOP_BLOCCHI ]; do sleep ${BLOCCHI_OGNI:-600}; giro; done
giro
