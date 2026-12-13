# Dati nei registri su f94b6e3

Riferimenti aggiornati rispetto a [DATI_6B](DATI_6B.md). Esame statico di worker.js ed eco/*.js senza consultare alcun registro. La priorità indica l’impatto di un’eventuale condivisione.

|Priorità|File e riga|Contenuto|Precauzione|
|---|---|---|---|
|Alta|worker.js:4264|Segnalazione con nomi di gioco e testo libero, che può includere recapiti|Limitare l’accesso e oscurare il testo nelle esportazioni|
|Alta|worker.js:3781,3788|Fino a 300 caratteri del messaggio di errore o della risposta del servizio email, possibile indirizzo|Conservare solo il codice di errore|
|Media|worker.js:7732,794,2801|Cambio di ruolo con soprannome e autore nel registro amministrativo|Pseudonimizzare nelle copie|
|Media|worker.js:225|Ultimo errore di invio, potenzialmente identificativo|Registrare conteggio e categoria|
|Media|worker.js:6893|URL ed eccezione, rischio di parametri sensibili|Omettere query e testo grezzo|
|Bassa|eco/worker_avventure.js:114|Eccezione durante la registrazione della lingua|Controllare che il messaggio non includa intestazioni|

Nei punti elencati non emerge stampa diretta del token di autenticazione. Passare una credenziale a una funzione non implica che venga scritta nel registro.
