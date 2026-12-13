## Classifica su 8d925c0

|Situazione|Esito|
|---|---|
|Due giocatori a 1.500|Ordine identico dopo ricalcolo sugli stessi ID|
|Mese e settimana vuoti|Zero risultati, nessuna posizione|
|Eliminato il primo a 2.000|Due righe e ordine invariato, ma totale 3 e posizione personale spostata di uno|
|Dopo 61 secondi simulati|Totale 2 e posizione corretta|

[Il server](../worker.js#L4883-L4930) conserva i valori per [15 secondi di default](../eco/cache_pubblica.json) e filtra i profili assenti durante la visualizzazione. La verifica di coerenza finale è eseguita come TODO finché il difetto si riproduce. La rotta non prevede il tipo stagione, quindi sono stati usati i due periodi disponibili.
