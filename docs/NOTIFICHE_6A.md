# Quando suona il Daily?

Il [telefono](../apps/gioco/lib/servizi/notifiche.dart#L24) imposta Roma. Il 15 gennaio le 21 a Roma corrispondono alle 15 a New York e alle 5 del giorno dopo a Tokyo. La scelta del giocatore non segue automaticamente il fuso del luogo.

La [pianificazione](../apps/gioco/lib/servizi/notifiche.dart#L52) aggiunge 24 ore se l'ora è passata. Al cambio di ora legale, verificare lo scarto di un'ora. Manca una fascia generale di silenzio notturno. Il promemoria locale usa la traduzione disponibile quando viene programmato.

La [notifica manuale](../worker.js#L212) usa la lingua del dispositivo, con ripiego italiano. Parte al momento dell'invio senza filtro locale. Test su date e traduzioni, nessun invio reale.
