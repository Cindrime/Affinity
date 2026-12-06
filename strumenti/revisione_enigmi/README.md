# Revisione degli enigmi esistenti (Claude)

- `campione_revisionato.json`: 20 enigmi del catalogo (`apps/gioco/assets/dati/enigmi.json`) rivisti, con esito (approvato, corretto o scartato), motivo, difficoltà prima e dopo, indizi originali e versioni nelle 6 lingue (it = scheda madre; en, es, pt, fr, de).
- `RESOCONTO.md`: lo stesso campione spiegato in italiano semplice per Andrei.
- `controlla.py`: controlli automatici (18 parole, numeri, radici, traduzioni, alfabeto, simboli chimici solo negli indizi 4 e 5). Uso: `python3 controlla.py campione_revisionato.json`.

Il catalogo del gioco non è stato modificato: questi file sono una proposta da approvare.
I file `enigmi_v2_*` del pilota con Mira (ramo prova/mira-enigmi) sono separati e non vengono toccati.

## Controlli aggiunti (approvati da Andrei il 6/12/2026)

1. `controlla.py` ora segnala anche indizi che dicono quasi la stessa cosa e frasi dove il genere grammaticale potrebbe tradire la risposta (come AVVISO da rileggere a mano).
2. `prova_vettori.py`: usa i vettori del gioco (`vettori.bin`, solo italiano). Se dopo i primi 2 indizi la soluzione è tra le 10 parole più vicine su 20.000, l'enigma è probabilmente troppo facile all'inizio.
3. `confronta_difficolta.py`: confronta la difficoltà stimata con quella che il gioco calcola dalle partite vere (`/api/difficolta?dettagli=1`, pagina pubblica di sola lettura). Da usare quando gli enigmi corretti saranno nel gioco da qualche settimana.
