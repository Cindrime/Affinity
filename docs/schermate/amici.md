# Amici

Serve a trovare altri giocatori, gestire gli inviti e scambiarsi sfide.

## Cosa vede chi gioca

Quando l’elenco è vuoto c’è un invito ad aggiungere un amico. Con amici presenti si possono proporre sfide, vedere gli esiti e reagire. La rimozione richiede conferma.

## Server e impostazioni

Sotto `/api/acc/`, `amici`, `inviti` e `sfide` leggono gli elenchi. Le modifiche usano `amico-aggiungi`, `amico-togli`, `sfida-crea` e `sfida-esito`. Blocco e segnalazione usano `giocatore-blocca` e `giocatore-segnala`.

L’interruttore `rimuovi_amico` controlla la rimozione anche dopo la conferma.

## Una proposta

Spiegare nella conferma in cosa differiscono rimuovere un amico e bloccarlo.
