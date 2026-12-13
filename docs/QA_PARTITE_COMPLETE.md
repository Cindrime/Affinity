# Collaudo delle partite nelle sei lingue

Base verificata: `eb7a188`, con il Worker locale e lo storage di prova in memoria. Lingue: italiano, inglese, spagnolo, francese, tedesco e portoghese brasiliano. Le 36 simulazioni arrivano all’esito e controllano i relativi contratti. I residui linguistici sono segnalati come riscontri distinti.

| Modalità | Percorso verificato per lingua | Riscontro |
|---|---|---|
| Classica | Coda, secondo giocatore, tentativo e vittoria sul Worker. Parola e indizi dal catalogo corrispondente all’ID. | Il server accetta la soluzione locale. Prima dell’ingresso del secondo giocatore, l’HTTP 409 dice «In attesa del secondo giocatore.» anche nelle cinque lingue straniere. |
| Daily | Enigma pubblico, soluzione, invio esito, posizione, ripetizione dell’invio e archivio. | Parola e indizi risultano nella lingua scelta. Il nome italiano del tema settimanale rimane dentro la frase localizzata. |
| Lampo | Cinque soluzioni nel simulatore client, chiusura sessione e cinque accrediti via API. | I messaggi provati hanno una traduzione. Su main il titolo in partita è `LAMPO` per tutte le lingue. La [#127](https://github.com/Cindrime/Affinity/pull/127) propone la correzione. |
| Svela | Cinque immagini e soluzioni nel simulatore client, messaggio per parola sconosciuta, riepilogo e premio via API. | Le cinque risposte usate hanno una voce nel vocabolario della lingua. Gli indizi del percorso provato sono visivi. |
| Detective | Caso completo scaricato dal Worker, sei capitoli, scelta del colpevole e del movente simulata e premio via API. | Con una traduzione disponibile, titolo, parola, aiuto, indizi e movente risultano localizzati. Il caso con sola traduzione inglese torna in inglese con `linguaTesto: "en"` per es, fr, de e pt-BR. |
| Party | Partita Rapido a due giocatori simulata. Round Classica, Telepatia e Gran finale, podio e premio via API. | Localizzati i messaggi provati di round, errore, soluzione e chiusura. |

Per Svela, il vocabolario distribuito contiene la risposta di 31 immagini su 33 in italiano, 32 in inglese, 29 in spagnolo, 31 in francese, 28 in tedesco e 30 in pt-BR. Il conteggio precede le eventuali equivalenze scaricate dall’app.

Il Worker gestisce il ciclo di Classica e Daily e la consegna dei casi. Per Lampo, Svela, Party e il verdetto di Detective, la prova riproduce il flusso client in Node e usa il Worker per gli accrediti. La verifica della UI Flutter e degli altri preset Party resta distinta.

```sh
node --import ./test/registra.mjs test/qa_partite_complete.test.mjs
```
