# Quando suona il Daily?

**Aggiornamento dopo la [#242](https://github.com/Cindrime/Affinity/pull/242).** Durante il controllo è cambiato il codice di riferimento.

- [Nuova versione](https://github.com/Cindrime/Affinity/blob/49c50b98/apps/gioco/lib/servizi/notifiche.dart#L19) · Il promemoria usa l'ora locale. Sono ammessi gli orari dalle 8 alle 21 comprese. Una scelta fuori fascia viene riportata alle 19. Il giorno successivo è calcolato sul calendario locale anche al cambio d'ora.
- [Viaggio](https://github.com/Cindrime/Affinity/blob/49c50b98/apps/gioco/lib/servizi/notifiche.dart#L46) · Quando manca il nome del fuso l'app ne sceglie uno con lo stesso scarto attuale. Potrebbe avere regole estive diverse. Verificare su telefono il passaggio in un altro paese.
- [Versione iniziale](https://github.com/Cindrime/Affinity/blob/422f0148/apps/gioco/lib/servizi/notifiche.dart#L24) · Il 15 gennaio le 21 di Roma corrispondevano alle 15 a New York e alle 5 del giorno dopo a Tokyo. La prova in Node verifica questa differenza e le cinque traduzioni del promemoria italiano.
- [Invio manuale](https://github.com/Cindrime/Affinity/blob/49c50b98/worker.js#L215) · La lingua viene dal dispositivo con ripiego italiano. La fascia locale del promemoria non equivale a un filtro per il pulsante di invio manuale.

Nessuna notifica reale inviata. La prova sul dispositivo resta aperta.
