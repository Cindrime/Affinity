# Risposte HTTP nel simulatore

|Condizione|Rotte sotto /api/acc/|Codici|
|---|---|---|
|Ospite|profilo, amici, classifica, tornei|401|
|Utente ordinario|admin-fasce, admin-interruttori|403|
|Profilo assente|profilo-pubblico, amico-aggiungi|404|
|Torneo assente|torneo-stato, torneo-risultato, torneo-mossa|404|
|Corpo vuoto|registra, entra, recupera|400, 401, 501|

Le prime quattro condizioni sono coerenti. Con corpo vuoto la registrazione rifiuta i dati, [entra](../worker.js#L4133) segue il percorso delle credenziali non valide e [recupera](../worker.js#L4185) verifica prima la disponibilità del servizio email. Il 501 dipende dall’ambiente locale.
