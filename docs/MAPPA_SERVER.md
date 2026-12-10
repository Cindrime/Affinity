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
| `/api/gestione/economia`, `/api/gestione/pubblicita` | Interruttori del pannello amministratore nel flusso di gestione in `worker.js` |

## Regole e dati

- [eco/config.js](../eco/config.js) contiene i tetti delle monete da partite,
  dei movimenti giornalieri, della migrazione e della spesa, oltre ai prezzi Aiuti.
- `Utenti` conserva profili, progressi ed economia. Nel suo storage,
  `d:<utente>` è il salvataggio, `eco:<utente>` il saldo, `mv:<utente>:<numero>`
  il registro e `lk:<chiave>` la chiave di idempotenza.
- `Raccolta` gestisce catalogo e casi, `Archivio` gli archivi e `Aspetto` i temi.
  I binding dei Durable Object e gli asset statici sono dichiarati in `wrangler.jsonc`.

## Test locali

Dalla radice del repository esegui `npm test`. Per una prova mirata del saldo:

```sh
node --import ./test/registra.mjs --test test/eco.test.mjs
```

[test/ambiente.mjs](../test/ambiente.mjs) costruisce l’ambiente in memoria.
