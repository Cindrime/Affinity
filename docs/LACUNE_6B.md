# Cosa rimane da verificare

- [Sfide](../worker.js#L6341) · Una data passata nel link viene ignorata. Manca una regola di scadenza verificabile.
- [Riapertura](../test/passaggi_6b.test.mjs#L41) · La pagina si riapre dopo una vittoria senza duplicarla. Da provare sul telefono la ripresa della partita.
- [Codice modificato](../worker.js#L6342) · Il server elimina alcuni caratteri e tronca a 80. Non conferma che il nuovo codice identifichi l’enigma voluto.
- [Archivio](../test/archivio_6b.test.mjs#L21) · Il server invia il controllo atteso. La prova rileva i dati alterati. Resta da verificare il recupero sul telefono dopo un download incompleto.
- [Conteggi](../eco/imbuto.js#L54) · I duplicati in sequenza sono coperti. Restano gli invii simultanei da due sessioni.
