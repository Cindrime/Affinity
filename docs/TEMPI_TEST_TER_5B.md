# Dieci file di test più lenti

Una misurazione locale per ciascuno dei 126 file di main 8d925c0. Node 24, un processo alla volta, incluso avvio e importazioni. Il tempo è quello trascorso, non il tempo CPU. Gli indizi vengono dal codice, senza profilazione. Per confermare un miglioramento confrontare le mediane di tre giri a parità di casi.

|File|Secondi|Possibile causa|Prova da fare|
|---|---:|---|---|
|[test/motore_lingue.test.mjs](../test/motore_lingue.test.mjs)|32.254|Confronti su cinque lingue e verifica di tutti i vettori|Condividere gli archivi immutabili caricati nello stesso processo|
|[test/eco.test.mjs](../test/eco.test.mjs)|14.774|Molti scenari indipendenti di economia e tornei|Separare i gruppi in processi mantenendo archivi isolati|
|[test/daily_lingue.test.mjs](../test/daily_lingue.test.mjs)|5.393|Selezione e traduzione del Daily con diverse disponibilità|Preparare una sola volta i cataloghi e clonare gli stati mutabili|
|[test/rivali.test.mjs](../test/rivali.test.mjs)|1.284|Code e partite con più profili|Riutilizzare le definizioni dei profili e ricreare le sessioni|
|[test/archivio_affinita.test.mjs](../test/archivio_affinita.test.mjs)|1.162|Calcolo CRC e ricomposizione delle parti|Condividere i byte di partenza e mantenere i confronti completi|
|[test/qa_partite_complete.test.mjs](../test/qa_partite_complete.test.mjs)|1.002|Partite su sei lingue, caricamento cataloghi e file|Leggere una sola volta le risorse comuni. Conservare tutti i casi|
|[test/qualificazioni.test.mjs](../test/qualificazioni.test.mjs)|0.87|Iscrizioni, partite e passaggi di settimana|Riutilizzare i dati base degli enigmi, separando i risultati|
|[test/pubblico_6b.test.mjs](../test/pubblico_6b.test.mjs)|0.807|Richieste simulate e ispezione delle risposte|Raggruppare le letture indipendenti con concorrenza limitata|
|[test/pagine_utenti_5a.test.mjs](../test/pagine_utenti_5a.test.mjs)|0.724|Diecimila profili con ordinamento e paginazione|Inserire gli stessi profili a blocchi nel simulatore|
|[test/qa_catalogo_modalita_lingue.test.mjs](../test/qa_catalogo_modalita_lingue.test.mjs)|0.559|Più modalità in sei lingue|Indicizzare il catalogo una volta per lingua|

Durante questa misura il file delle partite complete non ha trovato le risorse locali di Svela. Il suo tempo è parziale. Gli altri 125 file sono terminati senza errori.
