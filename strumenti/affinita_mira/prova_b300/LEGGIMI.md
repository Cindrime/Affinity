# Prova affinità su una scheda nuova (14/12/2026)

Gruppo fisso di lotti per misurare tempo e costo del giudizio di Mira (vLLM FP8, stesso prompt di `mira_tutte.py`) su qualsiasi scheda, confrontabile con H200 e A40.

- `lotti_b300.jsonl.gz`: 4.000 lotti da 150 parole, 577.556 coppie, 6 lingue (it 1.159 lotti)
  - **A** 2.000 lotti già giudicati da FP8 sull'H200: velocità e ripetibilità
  - **B** 1.500 lotti del modello compresso Q4 con punteggi ≥50 (falsi alti come coniglio/carotide), compresi tutti quelli di coniglio e cuoco
  - **C** 500 lotti di parole MAI giudicate (copertura), con i casi coniglio/talpa, tasso, castoro, scavare e cuoco/polizia
- `avvia_prova.sh PREZZO NOME [PAR]`: installa vLLM nightly, scarica il modello, avvia e lancia la prova; poi `rapporto.txt`
- `rapporto_b300.py`: lotti/min (totale e a regime), coppie/min, $ per 1.000 coppie, token/s, latenza, confronto A/B/C, riferimenti H200 e A40

Riferimenti (14/12): H200 vLLM FP8 840-1.000 lotti/min = 0,0006-0,0007 $ per 1.000 coppie; A40 llama Q4 31,4 lotti/min = 0,0021 $.
