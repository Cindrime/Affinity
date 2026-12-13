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
