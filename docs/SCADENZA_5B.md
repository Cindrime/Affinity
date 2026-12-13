## Sfide su f94b6e3

Il test usa 72 ore trascorse, a partire dal 28 marzo e dal 24 ottobre 2026. A 71 ore e a un millisecondo dal limite il link con scadenza esplicita permette di saltare il tutorial. A 72 ore esatte e subito dopo non lo permette più.

[Il codice](../eco/sfida_diretta.js#L24-L30) non calcola la scadenza a partire dalla prima partita. Con il flag giocato impedisce sempre di saltare il tutorial. Senza data e senza flag continua a permetterlo. Questi risultati riguardano il salto del tutorial. Non dimostrano che il link diventi inutilizzabile dopo tre giorni.
