# Server Allusive · 13 dicembre 2026

[Orientamento per Andrei](DOVE_6B.md) · [Indice di 258 percorsi e prefissi](ROTTE_6B.csv). L’indice raccoglie i percorsi scritti nel codice, compresi quelli interni. Il collegamento porta alla prima occorrenza. I percorsi costruiti a pezzi possono comparire solo come prefissi. I permessi dipendono anche dal metodo usato.

## Cosa può leggere chi gioca

Percorso | Uso e dati
---|---
[GET /api/enigmi e /api/categorie](../worker.js#L6277) | Catalogo e categorie approvate. La tassonomia parte dai file statici. Aggiunte e bozze sono riservate.
[GET /api/casi e /api/casi-lingue](../worker.js#L6250) | Storie Detective e lingue disponibili nella raccolta.
[GET /api/diario](../worker.js#L6304) | Diario nella lingua richiesta. Scrittura riservata.
[GET /api/versione e /api/evento](../worker.js#L6322) | Aggiornamento consigliato e singolo evento attuale.
[GET /api/daily, /api/daily/archivio, /api/enigma-settimana, /api/catalogo-modifiche](../worker.js#L6371) | Contenuti scelti dalla raccolta. POST /api/daily/esito registra il risultato anche per un ospite.
[GET /api/difficolta](../worker.js#L6364) | Difficoltà calcolata. Il ricalcolo è riservato.
[GET /api/aspetto, /api/motore/*, /api/affinita/disponibilita e /api/affinita/riga](../eco/worker_avventure.js#L100) | Personalizzazioni, file del motore e percentuali. Le immagini dei casi hanno il percorso /api/casi/img/*.
[GET /e/{codice} e POST /api/imbuto/link](../worker.js#L6341) | Pagina di sfida e conteggi dei clic. [POST /api/fb/eventi](../worker.js#L6406) alimenta le statistiche.

## Account e gestione

- [Account](../eco/worker_avventure.js#L30) · /api/acc/registra crea il profilo. /api/acc/io legge la sessione. /api/acc/espansioni e /api/acc/espansione-tappa seguono i progressi. /api/acc/movimento e /api/acc/partita-esito aggiornano il saldo.
- [Pannello nell’app](../worker.js#L7431) · /api/gestione/ richiede un amministratore. numerini conta le richieste, imbuto mostra i ritorni, registro elenca le azioni, pubblicita ed economia gestiscono le regole. [Anteprima, importazione e modifica delle avventure](../eco/worker_avventure.js#L14) hanno controlli dedicati.
- [Pannello web](../worker.js#L7695) · /api/admin è riservato. Non condividere il collegamento personale. Il pulsante App Store parte visibile, si nasconde svuotando il campo.
- [Guadagni](../eco/pubblicita.js#L17) parte spento. Video con premio predisposti, annunci fra partite spenti. [Espansioni](../eco/raccolta.js#L556) parte con bozze automatiche spente e pubblicazione degli album completi accesa.

## Proposte separate da main

- [Fasce](https://github.com/Cindrime/Affinity/pull/209) · Prova spenta. Roma come riferimento, poi gruppi locali per le qualificazioni se abilitati.
- [Scheda Daily](https://github.com/Cindrime/Affinity/pull/213) · /daily/scheda/{lingua}/{id}/{esito}/{indizi} mostra il risultato senza la soluzione.
- [Calendario](https://github.com/Cindrime/Affinity/pull/216) · /api/eventi è la lettura pubblica e /api/admin/eventi la gestione. Calendario ed esempio spenti.
- [Archivio](https://github.com/Cindrime/Affinity/pull/227) · /api/affinita/archivio restituisce versione e controlli. Scaricare le parti della stessa versione. I quattro pesi richiedono una configurazione valida.
- [Salvaserie](https://github.com/Cindrime/Affinity/pull/229) · Nella bozza avvisi e prima partita guidata sono già accesi. Non sono i valori di main.

## Prova locale

Con Node 24, dalla cartella principale esegui `npm test`. Per il solo imbuto usa `node --import ./test/registra.mjs --test test/imbuto.test.mjs`. [L’ambiente finto](../test/ambiente.mjs#L47) tiene i dati in memoria. Non occorre pubblicare nulla.
