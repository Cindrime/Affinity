# Tornei online

Permette di scegliere un torneo, verificare la quota e partecipare o seguire le partite.

## Cosa vede chi gioca

La scelta tiene conto di iscrizioni aperte e gare in corso. Nei tornei privati si entra con codice. Qualificazioni e finale hanno iscrizioni separate. La vista Party filtra l’elenco.

## Server e impostazioni

Sotto `/api/acc/`, `tornei` carica l’elenco. Creazione e ingresso usano `torneo-preventivo`, `torneo-crea`, `torneo-preventivo-iscrizione` e `torneo-unisciti`. Per le gare ci sono `torneo-stato`, `torneo-mossa` e `torneo-spettatore`. Le iscrizioni speciali usano `qualificazione-iscriviti` e `finale-iscriviti`.

Le regole `tornei.secondiEnigma`, `tornei.iscrizioniOre` e `tornei.minimoPartenza` regolano durata, iscrizioni e numero minimo. Prevalgono sui valori del server. Il file controlla anche `guadagniAccesi`.

## Una proposta

Mostrare quanti partecipanti mancano alla partenza accanto all’orario, quando il dato è disponibile.
