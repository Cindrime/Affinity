# Mappa del server Allusive

L’ingresso configurato in [wrangler.jsonc](../wrangler.jsonc) è
[eco/worker_avventure.js](../eco/worker_avventure.js). Gestisce avventure,
aspetto e copertine dei casi e passa le altre richieste a [worker.js](../worker.js).

| Rotte | Dove leggere il codice |
| --- | --- |
| `/api/enigmi`, `/api/daily`, `/api/daily/archivio`, `/api/catalogo-modifiche` | `worker.js`, classi e inoltro verso Raccolta |
| `/api/casi`, `/api/casi-lingue`, `/api/casi/img/*` | `worker.js`, `eco/worker_avventure.js` e `eco/copertine_casi.js` |
| `/api/acc/duello-classica-cerca`, `/api/acc/duello-mossa` | `worker.js` e [eco/percorsi.js](../eco/percorsi.js) per scelta e soluzione nella lingua del giocatore |
| `/api/motore/<lingua>/*`, `/api/affinita/riga` | [eco/motore_lingue.js](../eco/motore_lingue.js) per i file dei motori stranieri e [eco/affinita.js](../eco/affinita.js) per le righe binarie italiane |
| `/api/aspetto` e sottorotte | `eco/worker_avventure.js` e `eco/aspetto.js` |
| `/api/acc/economia`, `/api/acc/economia-avvia`, `/api/acc/movimento`, `/api/acc/partita-esito` | Inoltro in `worker.js`, calcoli in `eco/utenti.js`, saldo in `eco/ledger.js` |
| `/api/acc/espansioni`, `/api/acc/espansione-tappa` | Percorsi e progressi in `eco/worker_avventure.js` e `eco/avventure.js` |
| `/api/acc/elimina-account`, `/api/acc/giocatore-segnala`, `/api/acc/giocatore-blocca` | Durable Object Utenti, con pulizia dei progressi delle avventure all’ingresso |
| `/api/gestione/economia`, `/api/gestione/pubblicita` | Inoltro in `worker.js`. Gestione in `eco/utenti.js` e `eco/pubblicita.js` |

## Regole e dati

- [eco/config.js](../eco/config.js) contiene i tetti delle monete da partite,
  dei movimenti giornalieri, della migrazione e della spesa, oltre ai prezzi Aiuti.
- `cfg:eco` nello storage di `Utenti` contiene lo stato delle scritture del
  saldo. Le impostazioni di pubblicità e Guadagni sono in `cfg:pubblicita`.
- [eco/ledger.js](../eco/ledger.js) aggiorna saldo, movimento e chiave di
  idempotenza nella stessa transazione.

| Binding in Wrangler | Contenuto |
| --- | --- |
| `UTENTI` | Profili (`u:<utente>`) e salvataggi (`d:<utente>`). Saldo (`eco:<utente>`), movimenti (`mv:<utente>:<numero>`) e chiavi di idempotenza (`lk:<chiave>`). |
| `RACCOLTA` | Catalogo e casi (`gc:<numero>`). |
| `ARCHIVIO` | Copie di Utenti e Raccolta, con dati in `bk:` e metadati in `bm:`. |
| `ASPETTO` | Manifesto delle modifiche grafiche e testuali, immagini in `img:` e copertine dei casi in `caso:`. |
| `ASSETS` | File statici serviti dal Worker. Le esclusioni sono in [.assetsignore](../.assetsignore). |

Le chiavi della tabella appartengono allo storage dei rispettivi Durable Object.

## Lingue e contenuti per modalità

- **Classica.** Il duello usa un ID comune e verifica la risposta nella lingua del giocatore. Nell’app, il catalogo locale risolve l’ID in parola e indizi.
- **Daily.** `GET /api/daily` restituisce un enigma comune con le sei versioni, oppure `enigma: null` per il ripiego sul catalogo locale. L’archivio restituisce `giorni: []` quando è vuoto. Il nome del tema settimanale arriva in italiano, anche quando il contenuto è tradotto.
- **Detective.** `GET /api/casi?lingua=pt-BR` usa il codice interno `pt`. Se manca la traduzione, il ripiego inglese è dichiarato in `linguaTesto: "en"`. La chiamata senza lingua continua a restituire le versioni per i client precedenti. [Regole delle lingue dei casi](../eco/casi_lingue.js)
- **Lampo, Svela e Party.** La logica della partita e i relativi messaggi vivono nell’app. Le prove Node controllano i dati e i cataloghi usati dal client. Le schermate si verificano sul dispositivo.

## Contratti delle risposte e tetti

| Dato | Regola in `eco/config.js` |
| --- | --- |
| Saldo monete | Massimo 10.000.000. |
| Migrazione da telefono | Massimo 5.000 monete per i giocatori. Gli admin seguono il tetto del saldo. |
| Premi delle partite | Massimo 600 monete al giorno, dalle prime 60 partite conteggiate. |
| Movimenti soggetti a tetto | Massimo complessivo di 2.000 monete al giorno e limiti per voce. |
| Singola spesa | Massimo 5.000 monete. Il prezzo degli Aiuti è deciso dal listino server. |
| Rating classificata | Da 100 a 3.000, con valore iniziale 1.000. |

`GET /api/acc/economia` espone l’anteprima finché il saldo server non viene creato.
`GET /api/affinita/riga` restituisce byte e, per alcuni errori, il solo stato HTTP.
L’app mostra il messaggio JSON dell’account ricevuto dal server. La [#73](https://github.com/Cindrime/Affinity/pull/73) propone di tradurlo nel client.

La [#128](https://github.com/Cindrime/Affinity/pull/128) allinea gli importi delle risposte di partita e movimento e il registro ai crediti effettivi al tetto.

## Test locali

Dalla radice del repository esegui `npm test`. Per una prova mirata del saldo:

```sh
node --import ./test/registra.mjs --test test/eco.test.mjs
```

[test/ambiente.mjs](../test/ambiente.mjs) costruisce l’ambiente in memoria.
Le richieste di prova partono dal Worker di ingresso e usano storage e binding
simulati.

Il pacchetto di collaudo aggiunge due file. Esegui ciascun comando dal relativo ramo:

```sh
node --import ./test/registra.mjs test/qa_catalogo_modalita_lingue.test.mjs
node --import ./test/registra.mjs test/qa_risposte_numeri_server.test.mjs
```

Il primo file è nella [#127](https://github.com/Cindrime/Affinity/pull/127) e confronta sei lingue, risposte HTTP, cataloghi e messaggi. Il secondo è nella [#128](https://github.com/Cindrime/Affinity/pull/128) e verifica crediti, tetti e risposte senza dati.
