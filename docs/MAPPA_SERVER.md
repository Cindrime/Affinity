# Mappa del server Allusive

L’ingresso configurato in [wrangler.jsonc](../wrangler.jsonc) è
[eco/worker_avventure.js](../eco/worker_avventure.js). Gestisce avventure,
aspetto e copertine dei casi e passa le altre richieste a [worker.js](../worker.js).

| Rotte | Dove leggere il codice |
| --- | --- |
| `/api/enigmi`, `/api/daily`, `/api/daily/archivio`, `/api/catalogo-modifiche` | `worker.js`, classi e inoltro verso Raccolta |
| `/api/casi`, `/api/casi-lingue`, `/api/casi/img/*` | `worker.js`, `eco/worker_avventure.js` e `eco/copertine_casi.js` |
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

## Test locali

Dalla radice del repository esegui `npm test`. Per una prova mirata del saldo:

```sh
node --import ./test/registra.mjs --test test/eco.test.mjs
```

[test/ambiente.mjs](../test/ambiente.mjs) costruisce l’ambiente in memoria.
Le richieste di prova partono dal Worker di ingresso e usano storage e binding
simulati.
