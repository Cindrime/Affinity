# Lega settimanale

Mostra la posizione nella divisione e quanto manca alla fine della settimana.

## Cosa vede chi gioca

Prima di entrare in una lega si vede l’invito a giocare. In seguito compaiono posizione, punti e soglie di promozione o retrocessione. I premi dipendono dai dati ricevuti. Se manca la rete si può riprovare.

## Server e impostazioni

La richiesta `/api/acc/lega` legge la situazione del giocatore. Dopo un errore di rete la lettura può ripartire quando torna la connessione.

La presenza di una lega e le soglie arrivano dal server. Nessun interruttore remoto è letto direttamente nella schermata.

## Una proposta

Indicare la distanza in punti dalla zona promozione quando la classifica consente di calcolarla.
