# Risposte pubbliche del server

Il [test](../test/contratti_pubblici_5a.test.mjs) verifica i campi di primo livello con quattro enigmi sintetici e senza accesso alla rete. La selezione parte dalle dieci rotte della prova di carico #287 e aggiunge cinque rotte pubbliche del gioco. Non sono disponibili dati di traffico per stabilire la graduatoria di utilizzo.

| GET | Campi della risposta 200 |
|---|---|
| `/api/enigmi` | enigmi, n, scartati, totale |
| `/api/categorie` | conteggi, proposte, senzaCategoria |
| `/api/casi` | casi |
| `/api/casi-lingue` | casi, file, salvate |
| `/api/versione` | versione |
| `/api/evento` | evento |
| `/api/diario` | lingua, linguaDa, pagine, questa |
| `/api/daily` | enigma, giorno, temaSettimana |
| `/api/daily/archivio` | giorni, oggi |
| `/api/catalogo-modifiche` | corretti, portate, sospesi, tolti |
| `/api/enigma-settimana` | enigma |
| `/api/difficolta` | parole, partenza, quando |
| `/api/affinita/disponibilita` | privata |
| `/api/eventi` | eventi, versione |
| `/api/mappa` | parole, settimana, soglia |
