# Misure locali su f94b6e3

Eseguire `node --import ./test/registra.mjs tool/carico_locale_6b.mjs` dalla radice con Node 24.22.3. Ambiente di test in memoria con quattro enigmi sintetici, fetch esterno disattivato. Per ciascuna rotta 200 richieste consecutive, compresa la prima. Errori per eccezioni o risposte fuori 2xx. Il percentile 95 è il tempo in posizione 190 su 200.

|Rotta|Errori|Mediana ms|p95 ms|
|---|---:|---:|---:|
|/api/versione|0|0.045|0.288|
|/api/enigmi|0|0.069|0.354|
|/api/categorie|0|0.213|0.894|
|/api/casi|0|0.183|0.411|
|/api/casi-lingue|0|0.032|0.200|
|/api/evento|0|0.015|0.072|
|/api/diario|0|0.024|0.095|
|/api/daily|0|6.081|29.794|
|/api/daily/archivio|0|0.105|0.239|
|/api/difficolta|0|0.019|0.073|

Daily richiede più tempo delle altre nove rotte. La misura include il trattamento della risposta nel simulatore e non stima la latenza di rete o il comportamento con utenti concorrenti.
