#!/bin/bash
# Manda nel pannello admin («Da approvare») gli enigmi e i casi Detective di Mira che hanno passato tutti i controlli.
# enigmi/*.json = elenco di enigmi, ognuno con le lingue che ha (POST /api/enigmi: il server salta le parole già in coda o approvate)
# casi/*.jsonl  = una riga per caso: {"caso": {...}, "lingue": {"en": {...}, ...}} (POST /api/casi, poi /api/casi-lingua)
# Già inviati: strumenti/mira_import/inviati.txt (nome file), così rilanciarlo non manda doppioni.
set -euo pipefail
[ -n "${T:-}" ] || { echo "SEGRETO AFFINITY_TOKEN MANCANTE"; exit 1; }
S=https://affinity.sascau1607.workers.dev; D=strumenti/mira_import
touch $D/inviati.txt
for f in $D/enigmi/*.json; do
  [ -e "$f" ] || continue; grep -qxF "$f" $D/inviati.txt && { echo "già inviato: $f"; continue; }
  echo "== $f ($(jq length "$f") enigmi)"
  jq -e 'length>0 and all(.[]; (.lingue|length)>=1)' "$f" >/dev/null
  curl -sS -m 120 -A AllusiveMira/1.0 -X POST -H 'content-type: application/json' --data @"$f" "$S/api/enigmi?k=$T" | tee esito.json; echo
  jq -e '.salvati != null' esito.json >/dev/null
done
for f in $D/casi/*.jsonl; do
  [ -e "$f" ] || continue; grep -qxF "$f" $D/inviati.txt && { echo "già inviato: $f"; continue; }
  while IFS= read -r riga; do
    [ -n "$riga" ] || continue
    jq -c '[.caso]' <<<"$riga" > caso.json
    curl -sS -m 60 -A AllusiveMira/1.0 -X POST -H 'content-type: application/json' --data @caso.json "$S/api/casi?k=$T" | tee esito.json; echo
    n=$(jq -r '.n // empty' esito.json); [ -n "$n" ] || { echo "caso non salvato"; continue; }
    jq -c --arg id "caso-$n" '[.lingue | to_entries[] | .value + {id: $id, lingua: .key}]' <<<"$riga" > lingue.json
    curl -sS -m 60 -A AllusiveMira/1.0 -X POST -H 'content-type: application/json' --data @lingue.json "$S/api/casi-lingua?k=$T"; echo
  done < "$f"
done
