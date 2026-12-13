# Tempi locali con 10.000 profili sintetici

L’elenco utenti è la rotta più lenta. Restituisce tutti i profili e legge per ciascuno salvataggio, posta e segnalazioni di anomalie. Conviene provare una pagina di 100 utenti e caricare i dettagli solo quando si apre un profilo. Per la classifica il primo calcolo costa più delle letture successive con cache.

| Percorso | Prima richiesta (ms) | Mediana (ms) | Massimo (ms) |
|---|---:|---:|---:|
| /api/gestione/utenti | 229.54 | 159.94 | 249.28 |
| /api/gestione/pareri | 5.03 | 4.68 | 6.88 |
| /api/gestione/imbuto | 15.57 | 1.31 | 15.57 |
| /api/gestione/errori | 1.16 | 0.91 | 1.21 |
| /api/acc/classifica | 19.07 | 1.49 | 19.07 |

[Script ripetibile](../tool/misure_10000_5a.mjs) su f94b6e3b, Node 24.22.3. Avvio dalla radice con `node --import ./test/registra.mjs tool/misure_10000_5a.mjs`.

Undici richieste consecutive per rotta, inclusa la prima. Tutte e 55 hanno restituito 200. Il simulatore in memoria include la lettura del JSON. La rete è disattivata. Sono popolati profili, punteggi e salvataggi. Gli altri archivi sono vuoti. I tempi non stimano il carico concorrente in produzione.
