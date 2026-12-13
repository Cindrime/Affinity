# Cosa rimane dopo l’eliminazione

La [prova con due profili inventati](../test/riferimenti_account_5a.test.mjs#L5) usa il pulsante di eliminazione del giocatore tramite la sua rotta. Verifica profilo, salvataggio, sessione, punti settimanali e mensili, livello, duelli, amici, posta ricevuta e badge.

Nel Club attuale restavano il ruolo di vice, le richieste e tre elenchi personali. La [correzione](../worker.js#L3802) rimuove i riferimenti per identificativo e conserva i punti degli altri membri.

## Punti aperti

- Il parere di prova rimane associato al nickname. Il [server](../worker.js#L3794) indica una conservazione di 24 mesi per pareri e segnalazioni. Serve una decisione sulla separazione del nickname dai contenuti, incluse le foto. Un nome riutilizzato da un altro account non basta a identificare l’autore.
- Restano da verificare richieste ad altri Club, riepiloghi settimanali condivisi, messaggi già consegnati ad altri utenti, vecchie leghe e copie di sicurezza. La prova non certifica la cancellazione da questi archivi.
