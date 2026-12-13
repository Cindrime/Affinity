# Ripristino su una copia vuota

[Prova ripetibile](../test/r11_6a.test.mjs#L1) con due ambienti locali separati e il [codice di ripristino](../worker.js#L5822). Nessun accesso a dati reali.

Creati un profilo, un salvataggio e un elemento del catalogo. Dopo il backup si cambiano le destinazioni con due archivi vuoti. Il test confronta i tre valori riletti, inclusi i punti. Controlla anche il rifiuto di una data assente.

Esito atteso e verificato sul campione locale · tutti e tre i valori coincidono. Nessuna prova di volume o ripristino in produzione.

Il backup viene scritto in JSON in una cartella temporanea vuota e riletto in un nuovo archivio prima del ripristino. Si confrontano tutte le chiavi e i valori delle due destinazioni.
