# Prova locale del pannello

Usare [solo questi dati inventati](../test/esempi6.json#L1) nel simulatore. Nessun invio al pannello reale.

- [Badge](https://github.com/Cindrime/Affinity/pull/238) · Su un account fittizio senza premi, usare il blocco badge nella chiave badge6 seguita da due punti e dall'identificativo. Nell'anteprima risultano un bronzo Party e uno Tornei. Due sfide non bastano per Amici.
- [Imbuto](https://github.com/Cindrime/Affinity/pull/243) · Simulare il 13 dicembre. Il 10 entra un giocatore, conclude la prima partita e trova la parola. L'11 torna. Attesi un ritorno su uno e una prima partita guidata terminata nella versione con #203.
- [Regole](https://github.com/Cindrime/Affinity/pull/243) · Inserire 3 per la serie, 18 per l'ora e 4 per l'aiuto. Riaprire e verificare. Poi ripristinare 2, 17 e 3.

Il [test](../test/r15_6a.test.mjs#L1) verifica il formato e i conteggi comuni disponibili su main.
