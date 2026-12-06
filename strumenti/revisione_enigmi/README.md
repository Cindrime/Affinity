# Revisione degli enigmi esistenti (Claude)

- `campione_revisionato.json`: 20 enigmi del catalogo (`apps/gioco/assets/dati/enigmi.json`) rivisti, con esito (approvato, corretto o scartato), motivo, difficoltà prima e dopo, indizi originali e versioni nelle 6 lingue (it = scheda madre; en, es, pt, fr, de).
- `RESOCONTO.md`: lo stesso campione spiegato in italiano semplice per Andrei.
- `controlla.py`: controlli automatici (18 parole, numeri, radici, traduzioni, alfabeto, simboli chimici solo negli indizi 4 e 5). Uso: `python3 controlla.py campione_revisionato.json`.

Il catalogo del gioco non è stato modificato: questi file sono una proposta da approvare.
I file `enigmi_v2_*` del pilota con Mira (ramo prova/mira-enigmi) sono separati e non vengono toccati.
