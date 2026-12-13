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

[Prove dei pannelli](../test/errore_rotta_5a.test.mjs) e [prove aggiuntive](../test/errori_recenti_5a.test.mjs).
Il controllo riguarda le rotte sopra, senza cambiare i messaggi delle sessioni e i percorsi della #222.
