# Come viene scelta la lingua

|Ingresso|Da dove arriva la lingua|Se manca|
|---|---|---|
|[Daily](../worker.js#L1748)|Parametro lingua, parte prima del trattino in minuscolo|Italiano|
|[Casi](../eco/casi_lingue.js#L63)|Parametro lingua, traduzione richiesta e poi inglese|Elenco per le versioni precedenti. I casi solo italiani restano italiani|
|[Account](../worker.js#L4308)|Corpo lingua valido nelle richieste che ammettono scrittura|Non sostituisce la preferenza già salvata|
|[Club](../worker.js#L5733)|Corpo, poi prime due lettere di Accept-Language|Lingua dell’account|
|[Duello](../worker.js#L4542) crea, invita, entra, stato e mossa|Corpo lingua del partecipante. Lo stato può aggiornare la preferenza della partita|Italiano in creazione. In attesa si usa anche la preferenza salvata|
|[Lega](../worker.js#L4855), [serale](../worker.js#L4950), [torneo](../worker.js#L4989), [sfida Club](../worker.js#L5898)|Corpo lingua per validare la soluzione|Italiano|
|[Ricerca duello](../worker.js#L5052)|Corpo lingua alla formazione della coppia|Italiano|

[Il validatore](../eco/percorsi.js#L10-L11) riconosce pt. Se riceve pt-BR intero ricade su it. Daily separa il suffisso prima di validare. Un risultato in lingua non garantisce che anche gli errori siano tradotti.
