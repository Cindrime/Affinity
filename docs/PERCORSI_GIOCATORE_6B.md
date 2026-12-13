# Cosa succede quando un giocatore…

## Inizia a giocare

1. Il gioco usa la lingua scelta per i testi disponibili.
2. Se entra da una sfida, vede l’invito nella sua lingua.
3. Può affrontare il primo enigma e leggere gli indizi.
4. Nel profilo vuoto trova l’invito a giocare.
5. Al primo ritiro del premio di accesso riceve 10 monete.
6. Dopo una partita può controllare lo storico nel [profilo](../apps/gioco/lib/schermate/profilo.dart#L325).

## Torna dopo una settimana di assenza

1. Riapre il gioco con lo stesso account.
2. Al ritiro il server controlla la [data dell’ultimo premio](../eco/utenti.js#L1291-L1298).
3. Dopo la pausa il calendario dei premi riparte dal giorno uno.
4. Il primo premio vale di nuovo [10 monete](../eco/config.js#L251).
5. Un altro ritiro nella stessa giornata non aggiunge monete.
6. Può aprire il Daily di oggi o consultare l’archivio.

## Vince la finale del circuito

1. Il server chiude la gara e calcola la classifica.
2. Per il podio reale conta chi ha risolto almeno un enigma.
3. Il primo tra i giocatori reali riceve [30 giorni senza video](../eco/utenti.js#L792-L809).
4. Se ha già giorni disponibili, i nuovi si aggiungono alla scadenza.
5. Ottiene anche un ticket per il Mondiale.
6. Può controllare il premio e la disponibilità del ticket nei [tornei](../eco/utenti.js#L469-L474).
