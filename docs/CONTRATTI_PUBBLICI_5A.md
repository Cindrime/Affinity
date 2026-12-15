# Risposte pubbliche del server

Il [test](../test/contratti_pubblici_5a.test.mjs) verifica i campi di primo livello con quattro enigmi sintetici e senza accesso alla rete. La selezione parte dalle dieci rotte della prova di carico #287 e aggiunge cinque rotte pubbliche del gioco. Non sono disponibili dati di traffico per stabilire la graduatoria di utilizzo.

| GET | Campi della risposta 200 |
|---|---|
| `/api/enigmi` | enigmi, n, scartati, totale |
| `/api/categorie` | conteggi, proposte, senzaCategoria, tassonomia |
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

## Rotte con interruttore

Il test usa la memoria locale, cambia la configurazione tra due richieste e controlla l’intera risposta a funzione spenta. La risposta è HTTP 200 salvo dove indicato. Un caso può essere nullo anche a funzione accesa se manca un caso pubblicato.

| GET | Campi a funzione accesa | A funzione spenta |
|---|---|---|
| `/api/frase-del-giorno` | frase, giorno, lingua | HTTP 404 con `errore="non_trovato"` |
| `/api/parola-settimana` | attivo, dal, lingua, parola, version | solo `attivo=false`, `version=1` |
| `/api/modalita-settimana` | attivo, dal, lingua, modalita, testo, version | solo `attivo=false`, `version=1` |
| `/api/enigma-consigliato` | attivo, giorno, id, version | solo `attivo=false`, `version=1` |
| `/api/caso-settimana` | caso | `caso=null` |
| `/api/novita` | novita | `novita=[]` |
| `/api/consigli-caricamento` | consigli | `consigli=[]` |
| `/api/promemoria-ospite?partite=5` | promemoria | `promemoria=null` |
| `/api/versione-minima?versione=1.0.0` | aggiorna, attivo, minima, testi, version | `version=1`, `attivo=false`, `aggiorna=false`, `minima=null`, `testi=null` |
