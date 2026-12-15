# Dati personali nelle risposte pubbliche dopo la PR #498

Il test confronta il corpo JSON ricevuto da un ospite con quello ricevuto
da un giocatore autenticato. Usa un profilo fittizio e inserisce nella
configurazione un autore con email, identificativo e token di prova.

| Rotta GET | Campi ammessi oltre ad `attivo` e `version` |
| --- | --- |
| `/api/parola-settimana` | `dal`, `lingua`, `parola` |
| `/api/modalita-settimana` | `dal`, `lingua`, `modalita`, `testo` |
| `/api/enigma-consigliato` | `giorno`, `id` dell’enigma |
| `/api/versione-minima` | `aggiorna`, `minima`, `testi` |

A funzione disattivata solo la versione minima mantiene i campi aggiuntivi.
Il test controlla le chiavi di primo livello e cerca nel JSON completo
i valori di prova e i nomi dei campi riservati. Il confronto riguarda
il corpo delle risposte simulate e non copre le intestazioni HTTP.

Le 96 letture combinano quattro rotte, due stati, sei lingue richieste
(it, en, es, fr, de, pt-BR) e due modalità di accesso.

```sh
node --import ./test/registra.mjs --test test/riserva_pubbliche_498.test.mjs
```
