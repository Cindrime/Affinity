# Club

Consente di trovare una squadra, crearla e partecipare alle attività comuni.

## Cosa vede chi gioca

Chi non ha un club può cercarlo o scegliere nome e sigla. Chi è già membro trova attività, cassa e sfide. I comandi di gestione dipendono dal ruolo.

## Server e impostazioni

Sotto `/api/acc/`, `club` legge la squadra e `club-cerca` trova altri gruppi. Si usano `club-crea`, `club-entra`, `club-chiedi` e `club-esci` per entrare o uscire. Tra le azioni dei membri ci sono `club-dona` e `club-enigma`. La gestione usa anche `club-modifica` e `club-cedi`.

Contano l’account, l’appartenenza e il ruolo. Il file non legge direttamente interruttori remoti.

## Una proposta

Prima della cessione indicare quali comandi resteranno al precedente responsabile.
