# Duelli, proposte e storico

Queste schermate servono a sfidare un giocatore, proporre enigmi e rivedere le parole giocate.

## Cosa vede chi gioca

Nel duello si crea o si raggiunge una sfida, si attende l’avversario e si gioca. Le proposte hanno un elenco separato. Lo storico raccoglie le partite già disputate.

## Server e impostazioni

Le rotte sotto `/api/acc/` per i duelli sono `duello-crea`, `duello-entra`, `duello-stato`, `duello-mossa` e `duello-annulla`. Per consultare e ritirare le proposte si usano `proposte` e `proposta-ritira`.

Le azioni online dipendono dall’accesso all’account. Il file non legge direttamente interruttori remoti.

## Una proposta

Distinguere con un messaggio l’attesa di un avversario dalla perdita della connessione.
