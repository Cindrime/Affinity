# Come leggere i registri del server

Gli esempi sono inventati. Parti dall’ora, dalla funzione e dal numero di persone coinvolte. Copia solo queste informazioni e il codice di errore. Non inoltrare la riga originale.

|Esempio|Cosa significa|Quando intervenire|
|---|---|---|
|14:02 · Daily · 200|Richiesta gestita|Controlla il risultato se il giocatore vede ancora un errore|
|14:04 · profilo · 400|Dati da correggere|Se capita a molti dopo lo stesso passaggio|
|14:05 · accesso · 401 o 403|Sessione scaduta o permesso assente|Se più utenti autorizzati restano fuori|
|14:07 · torneo · 404 o 409|Elemento assente o azione non più disponibile|Controlla scadenza e stato della gara|
|14:09 · scheda · 429|Richieste troppo frequenti|Aspetta prima di riprovare|
|14:10 · salvataggio · 503|Servizio indisponibile o scritture sospese|Urgente se ripetuto o se i progressi non si salvano|
|14:11 · [invii falliti](../worker.js#L247) · 2|Notifiche non consegnate|Controlla se gli invii successivi riprendono|
|14:12 · [recupero](../worker.js#L3832) · invio rifiutato|Il servizio email non ha accettato il messaggio|Urgente se nessuno riceve il codice|
|14:13 · [registro backup](../worker.js#L6150) · non aggiornato|Manca la conferma nel registro|Verifica separatamente l’esistenza dell’ultima copia|

Se sospetti perdita di progressi o doppi addebiti, avvisa subito chi gestisce il servizio. Non ripetere acquisti come prova.
