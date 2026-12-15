# Profilo

Riunisce i progressi personali e le informazioni che il giocatore mostra agli altri.

## Cosa vede chi gioca

L’ospite trova l’invito ad accedere. Con un account si possono modificare il nome e la frase di stato. Durante il salvataggio dello stato il comando resta bloccato. In caso di errore compare un avviso.

## Server e impostazioni

Il profilo visibile agli altri si legge da `/api/acc/profilo-pubblico`. Nome e stato si salvano con `/api/acc/profilo`.

La disponibilità dei comandi dipende dall’account e dalla sessione. Il file non legge interruttori remoti.

## Una proposta

Affiancare alle modifiche una piccola anteprima di quello che vedranno gli amici.
