# Archivio Daily

Permette di recuperare i Daily dei trenta giorni precedenti.

## Cosa vede chi gioca

In alto si vedono la serie e la parola della settimana quando disponibile. L’elenco distingue le giornate giocate da quelle da recuperare. Solo le seconde hanno il comando «Gioca». Se manca l’elenco si può riprovare.

## Server e impostazioni

La richiesta `/api/daily/archivio` fornisce i giorni disponibili. Per le date mancanti si usa il catalogo locale. La parola della settimana arriva da `/api/parola-settimana`.

Il periodo è fissato a trenta giorni. La lingua determina quali enigmi del server possono essere mostrati. Il file non legge direttamente interruttori remoti.

## Una proposta

Permettere di scorrere soltanto le giornate ancora da recuperare.
