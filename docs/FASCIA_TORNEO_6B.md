# Quando silenziare il torneo delle 20.50 di Roma

La decisione del 13 dicembre ammette gli avvisi dalle 08.00 incluse alle 22.00 escluse nel fuso del giocatore. La [programmazione esistente](../apps/gioco/lib/servizi/notifiche.dart#L237-L254) ripete l’orario romano senza controllare questa fascia. Il [test](../test/finestra_torneo_6b.test.mjs) calcola i risultati attesi. Non invia avvisi e non modifica la programmazione.

|Giorni del 2026|Roma|Istanbul|Tokyo, giorno dopo|New York|
|---|---|---|---|---|
|28 marzo e 25 ottobre|20.50 sì|22.50 no|04.50 no|15.50 sì|
|29 marzo e 24 ottobre|20.50 sì|21.50 sì|03.50 no|14.50 sì|

Il caso decisivo è Istanbul. Il telefono resta nello stesso fuso, ma la decisione cambia con l’ora italiana. Verificare la singola ricorrenza anche dopo un viaggio e annullare eventuali avvisi già pianificati fuori fascia. Nessun rinvio al mattino, quando il torneo è già finito.

Ripetere con `node --test test/finestra_torneo_6b.test.mjs`. Le due prove controllano anche 07.59, 08.00, 21.59 e 22.00. Resta da verificare il comportamento sul dispositivo dopo l’intervento sul codice dell’app.
