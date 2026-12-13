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
# Server Allusive

[Ingresso](../eco/worker_avventure.js#L85) → [server principale](../worker.js#L6365) → [archivi](MAPPA_SERVER.md#L26). L'app invia richieste al Worker. Le operazioni private richiedono la sessione o i permessi di amministratore.

|Accesso e percorso|Cosa fa e dove|
|---|---|
|Pubblico /e/{id}, /a/{codice}|Apre un enigma o un invito. Le [visite](../eco/imbuto.js#L130) sono aggregate in Raccolta|
|Pubblico /api/daily, /api/daily/archivio, /api/enigmi, /api/catalogo-modifiche|Daily e catalogo di Raccolta|
|Pubblico /api/casi, /api/casi-lingue, /api/casi/img/*|Episodi di Raccolta e [copertine](../eco/copertine_casi.js#L1)|
|Pubblico /api/aspetto, /api/motore/*|Manifesto in Aspetto e dati della lingua|
|Pubblico /api/fb/eventi|Riceve eventi per l'imbuto in Raccolta|
|Account /api/acc/registra, /api/acc/login, /api/acc/io, /api/acc/salva|Apre la sessione, legge e salva i progressi in Utenti|
|Account /api/acc/economia, /api/acc/movimento, /api/acc/partita-esito|[Saldo e movimenti](../eco/ledger.js#L1) in Utenti. Verificare cfg:eco prima di attivare scritture|
|Account /api/acc/tornei, /api/acc/torneo-*, /api/acc/club-*, /api/acc/stanza-*|Iscrizioni, classifiche, club e Party in Utenti|
|Admin /api/admin, /api/gestione/*|Account, regali, imbuto, economia, pubblicità e pubblicazione. [Configurazione](../eco/config.js#L1)|

## Proposte separate, da verificare prima di usarle

|Bozza|Comando e valore iniziale|
|---|---|
|[Fasce](https://github.com/Cindrime/Affinity/blob/codex-a/tornei-fusi/eco/fasce_tornei.js#L1)|Admin → Fasce. Spento, vale Roma. Utenti conserva cfg:fasce:v1|
|[Scheda Daily](https://github.com/Cindrime/Affinity/blob/codex-a/daily-scheda/eco/daily_scheda.js#L1)|/daily/scheda/{lingua}/{id}/{esito}/{indizi} genera un'anteprima pubblica senza soluzione, senza salvare dati|
|[Eventi](https://github.com/Cindrime/Affinity/blob/codex-a/eventi/eco/eventi_5a.js#L1)|/api/admin/eventi → /api/eventi. Calendario spento in Utenti|
|[Badge](https://github.com/Cindrime/Affinity/pull/238)|/api/admin/badge. Anteprima in lettura, assegnazioni spente in Utenti|
|[Sfida](https://github.com/Cindrime/Affinity/pull/240)|/api/admin/sfida-diretta. Spento. /e/{id} con formato=json, avvio=1 e ospite=1 restituisce il suggerimento|
|[Nuovi](https://github.com/Cindrime/Affinity/pull/243)|/api/admin/nuovi. Manifesto Aspetto. Serie 2, ora 17, indizi 2, aiuto dopo 3 tentativi. Timer e tetto mensile inattivi|

## Prova locale

Con Node 24, dalla radice esegui `npm test`. Per il solo imbuto usa `node --import ./test/registra.mjs --test test/imbuto.test.mjs`. L'[ambiente](../test/ambiente.mjs#L1) usa dati inventati in memoria. Per le bozze esegui le prove sul rispettivo ramo.

[Indice dei percorsi nel codice](ROTTE_6A.md) · [Mappa rapida](DOVE_6A.md)
