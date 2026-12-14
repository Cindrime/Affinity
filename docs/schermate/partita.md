# Partita

Il giocatore cerca una parola usando gli indizi e la percentuale di affinità dei tentativi.

## Cosa vede chi gioca

La tastiera permette di provare una parola. Dopo ogni tentativo valido la percentuale aiuta a decidere cosa scrivere. Il giocatore può richiedere indizi o svelare la soluzione. In allenamento offline il confronto avviene sul telefono.

## Server e impostazioni

In Classica, per alcuni enigmi italiani con account, `/api/acc/affinita-tentativo` valuta la parola. La segnalazione di un problema usa `/api/acc/segnala-problema`.

La valutazione privata richiede `affinitaPrivataAttiva`, lingua e motore italiani e un enigma del catalogo. Non si applica a ogni tentativo.

## Una proposta

Quando manca una percentuale, spiegare se serve la rete o se la parola non è nel dizionario.
