# Avventura

Organizza gli enigmi in livelli a tema, con stelle, forzieri e una sfida finale.

## Cosa vede chi gioca

Il percorso distingue livelli aperti e bloccati. Con uno o due indizi si ottengono tre stelle, con tre o quattro se ne ottengono due e con cinque una. Il forziere mostra le stelle richieste e se è già aperto.

## Server e impostazioni

Il percorso usa il catalogo e i progressi sul telefono. Se mancano dati per valutare una parola, il servizio condiviso può richiedere `/api/affinita/riga`.

La funzione `regolaStelleAvventura` spiega il conteggio. Non è un interruttore remoto. L’accesso ai livelli dipende dai progressi.

## Una proposta

Quando mancano stelle per il forziere, suggerire un livello già superato in cui se ne possono ancora guadagnare.
