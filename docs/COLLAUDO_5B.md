1. [Imbuto](../test/imbuto_5b.test.mjs) · Dieci casi coprono doppioni, vittorie, sconfitte, telefoni assenti o già attivi, giorni 1, 2, 6 e 7 e mezzanotte italiana.
2. [Sfida](../worker.js#L6341) · L’ospite può riaprire lo stesso link in più lingue. La pagina ignora la data indicata e non sa se la partita è già finita.
3. Restano da provare il ritorno dopo una partita completata sul telefono e la gestione di un enigma ritirato.
4. [Affinità](../tool/affinita_5b.test.mjs) · Con i moduli della [#200](https://github.com/Cindrime/Affinity/pull/200) eseguire `node --test tool/affinita_5b.test.mjs`. Su main le prove attendono i moduli.
5. Restano da verificare download interrotto su telefono, archivio danneggiato sul dispositivo e conteggi con più richieste simultanee.
