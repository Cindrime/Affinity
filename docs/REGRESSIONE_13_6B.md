# Regressione del 13 dicembre

Su main f94b6e3, con Node 24.22.3, due esecuzioni consecutive di `npm test` senza filtri. Ciascuna supera 414 prove su 414, con zero fallimenti, salti e TODO. Durata complessiva di ciascun giro 43,74 e 42,87 secondi.

| Prove sopra un secondo | Prima (s) | Seconda (s) |
|---|---:|---:|
| Vettore per ogni soluzione tradotta |34,93|34,74|
| Surrexi, pass e restituzione messaggi |5,14|5,14|
| Plus e conferma abbonamento |5,12|5,10|
| Surrexi, modalità di pagamento |5,06|5,08|

Nessun esito alterno osservato. Due giri non escludono guasti intermittenti. I file girano in parallelo, quindi le durate non si sommano. Il risultato riguarda la suite Node sul codice integrato, senza attribuire la copertura a singole PR.
