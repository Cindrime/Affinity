# Richieste locali non valide

Simulatore isolato, nuovo profilo sintetico a ogni caso. POST su /api/acc/ con JSON incompleto, oggetto vuoto o campi di tipo inatteso. Nessuna risposta 5xx in 45 prove. Un 200 indica che la richiesta è stata gestita, anche quando i campi non servono alla lettura. Su salva il 413 va distinto da un errore di sintassi.

|Rotta|JSON incompleto|Vuoto|Tipi errati|
|---|---|---|---|
|profilo|400|200|400|
|classifica|400|200|200|
|salva|400|413|413|
|amici|400|200|200|
|amico-aggiungi|400|404|404|
|attivita-amici|400|200|200|
|profilo-pubblico|400|404|404|
|tornei|400|200|200|
|torneo-stato|400|404|404|
|torneo-preventivo|400|400|400|
|torneo-mossa|400|404|404|
|economia|400|200|200|
|movimento|400|400|400|
|serale|400|200|200|
|qualificazione-iscriviti|400|409|409|
