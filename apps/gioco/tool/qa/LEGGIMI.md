# Prove QA di Allusive nelle 6 lingue

Prove da giocatore, non da programmatore: aprono il gioco come dopo il primo avvio
(motore caldo/freddo della lingua già sul telefono, preso da `data/motore/<xx>`),
senza mai chiamare il server vero.

- `testi_lingue_test.dart`: apre ~50 schermate in it/en/es/pt/fr/de e salva in
  `testi/<xx>.json` i testi che il giocatore vede; `testi/errori.json` raccoglie crash e
  testi tagliati. Confrontare con l'italiano: un testo uguale all'italiano in un'altra
  lingua è quasi sempre una frase dimenticata.
- `partite_lingue_test.dart`: un giocatore finto gioca davvero Intruso, Ordina, Ponte,
  Catena, Svela, Al contrario, Allenamento e Classica in ogni lingua (tastiera del gioco,
  scelte, pulsanti fino alla fine). Fallisce se c'è un errore o se il caldo/freddo usa il
  motore di un'altra lingua; in `partite/rapporto.txt` scrive monete prima/dopo e le frasi
  rimaste in italiano.

Uso, da `apps/gioco`:

    flutter test tool/qa/testi_lingue_test.dart
    flutter test tool/qa/partite_lingue_test.dart
