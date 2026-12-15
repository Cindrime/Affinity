# Detective

Il giocatore sceglie un caso, raccoglie indizi e arriva alla soluzione.

## Cosa vede chi gioca

La libreria mostra i casi disponibili e permette di riprendere quello in corso. Se non ci sono casi il messaggio è diverso da quello di un caricamento fallito. Nel caso si completano le parole mancanti prima di formulare l’accusa.

## Server e impostazioni

Il catalogo usa `/api/casi?tipi=mistero`, le copertine usano `/api/casi/img/` seguito da identificativo e tipo. Il caso settimanale arriva da `/api/caso-settimana`. Creare un nuovo caso passa da `/api/aehtra/chat`.

La Home controlla `detective` per gli eventi. Il libro per creare un caso appare solo con `creazioniDisponibili`.

## Una proposta

Nella libreria indicare anche il capitolo da cui si riprenderà.
