# Formati di riferimento

Node 24, Intl, 13 dicembre 2026 alle 17.05 UTC. Esempio in euro a parità di importo, senza conversione. Inglese statunitense come esempio a 12 ore. Le impostazioni del telefono possono essere diverse.

|Lingua|Data breve|Ora|Numero|Prezzo|
|---|---|---|---|---|
|it|13/12/26|17:05|12.345,67|2,99 €|
|en-US|12/13/26|5:05 PM|12,345.67|€2.99|
|es|13/12/26|17:05|12.345,67|2,99 €|
|fr|13/12/2026|17:05|12 345,67|2,99 €|
|de|13.12.26|17:05|12.345,67|2,99 €|
|pt-BR|13/12/2026|17:05|12.345,67|€ 2,99|

Il [server](../eco/config.js#L307) conserva il prezzo del pacchetto da 3.300 monete come testo italiano. Riutilizzarlo direttamente in inglese o portoghese darebbe un formato diverso dalla tabella. Usare il testo del negozio nella conferma. Il [test](../test/formati_6b.test.mjs) confronta l’importo riformattato e controlla il sorgente Dart dei separatori. Data e ora sono riferimenti Intl, non una prova di rendering Flutter.
