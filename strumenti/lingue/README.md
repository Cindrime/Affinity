# Allusive nelle 6 lingue (strumenti)

- `catalogo_lingue.py`: crea `apps/gioco/assets/dati/enigmi_lingue.json` (traduzioni degli enigmi del catalogo) dalla revisione e da `catalogo_extra.json`.
- `prepara_motore_lingua.py`: crea il motore caldo/freddo di una lingua (`data/motore/<xx>/`) dai vettori fastText addestrati da noi su Leipzig (CC BY). Si fa girare sulla A100 con il workflow `thunder-motori-lingue` del repository surrexi.
- Il server serve i motori su `/api/motore/<xx>/` (eco/motore_lingue.js); l'app li scarica alla prima apertura nella lingua del giocatore.

Nota: le unioni con «[skip ci]» nel titolo saltano anche la pubblicazione del Worker su Cloudflare. Per non far partire la build iOS usare «[no release]» oppure toccare solo file fuori da apps/gioco.
