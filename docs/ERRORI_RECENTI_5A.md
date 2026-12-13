# Errori delle rotte recenti

Gli errori sotto restituiscono un solo campo JSON, `errore`. I codici HTTP restano invariati. Le risposte HEAD non hanno corpo.

| Rotta | Esito controllato |
|---|---|
| /api/motore/… | 404 |
| /api/diario-lingue | 403 |
| /api/imbuto/link | 400 e 413 |
| /api/admin/eventi | 403 e 400 |
| /api/admin/badge | 403 e 400 |
| /api/admin/sfida-diretta | 403 e 400 |
| /api/admin/nuovi | 403 e 400 |
| /api/eventi | 405 e 429 con attesa |
| /daily/scheda/… | 404 e 429 con attesa |
| /condividi/… | 405 con metodi ammessi |
| /api/affinita/archivio | 405 |
| /api/affinita/archivio/… | 503 con attesa |
| /api/acc/admin-fasce (interna) | 403 |
| /api/acc/apple | 401 |
| /api/acc/parere | 400 |
| /api/acc/push-token | 400 |
| /api/acc/giocatore-blocca | 404 |
| /api/acc/giocatore-segnala | 404 |
| /api/gestione/numerini | 403 senza ruolo admin |
| /api/gestione/registro | 403 senza ruolo admin |
| /api/gestione/pubblicita | 403 senza ruolo admin |
| /api/gestione/elimina-account | 403 senza ruolo admin |
| /api/gestione/codice-password | 403 senza ruolo admin |
| /api/gestione/pareri | 403 senza ruolo admin |
| /api/gestione/push | 403 senza ruolo admin |
| /api/gestione/push-traduci | 403 senza ruolo admin |
| /api/gestione/errori | 403 senza ruolo admin |
| /api/gestione/imbuto | 403 senza ruolo admin |

Per le rotte account e gestione già in formato JSON le prove verificano stato e campo di errore, mantenendo i testi mostrati dal client.

[Prove dei pannelli](../test/errore_rotta_5a.test.mjs) e [prove aggiuntive](../test/errori_recenti_5a.test.mjs).
Il controllo riguarda le rotte sopra, senza cambiare i messaggi delle sessioni e i percorsi della #222.
