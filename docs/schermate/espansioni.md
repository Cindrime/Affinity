# Espansioni

Permette di esplorare pacchetti di enigmi, provare un esempio e continuare il percorso acquistato.

## Cosa vede chi gioca

L’ospite vede l’invito ad accedere per acquistare. Dove è prevista una prova si può giocare gratis. Se il prezzo non arriva, la schermata non promette un pacchetto gratuito. Dopo l’acquisto si può procedere per tappe.

## Server e impostazioni

Il catalogo usa `/api/acc/espansioni`. L’acquisto passa da `/api/acc/espansione-acquista`. Il risultato della tappa va in coda per `/api/acc/espansione-tappa`.

Contano account, proprietà del pacchetto e dati dell’offerta. Il file non legge direttamente interruttori remoti.

## Una proposta

Distinguere le tappe già registrate da quelle in attesa di sincronizzazione.
