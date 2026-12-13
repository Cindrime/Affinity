## Nome visibile su f94b6e3

|Valore|Registrazione|Profilo|
|---|---|---|
|Vuoto|400|200, nome precedente|
|Soli spazi|400|400|
|Emoji singola|200|200|
|Spazi interni doppi|conservati|conservati|
|24 lettere|invariate|invariate|
|5.000 lettere|prime 24|prime 24|
|22 lettere e una luna|integro|integro|

Con 23 lettere e una luna il profilo restituisce una metà della coppia UTF-16. Il test esegue il caso e lo marca TODO quando riproduce il difetto. [pulisciNome](../worker.js#L3658) dovrebbe rispettare i confini dei caratteri. Il nickname ha regole separate.
