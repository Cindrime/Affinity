# Licenze e dati nei registri

## Materiale delle ultime due settimane

Confronto fra [29 novembre](https://github.com/Cindrime/Affinity/commit/2bec19c) e [13 dicembre](https://github.com/Cindrime/Affinity/commit/422f014). Il [prospetto](LICENZE_6B.csv) confronta 40 dichiarazioni dei tre manifesti Dart, incluse voci di sviluppo e ripetute, e 12 file di dati del gioco. Non è possibile certificare che tutte le attribuzioni siano complete.

- [Crediti](../CREDITI.txt) e [avvisi web](../gioco/assets/NOTICES) hanno scopi diversi. Per 32 dichiarazioni compare il nome negli avvisi web. Per le altre otto verificare se si tratta di strumenti di prova, componenti interni o dipendenze fornite dal sistema. L’assenza del nome non dimostra un illecito.
- Esempi verificabili negli avvisi sono [archive](../gioco/assets/NOTICES#L1545) con MIT e [google_mobile_ads](../gioco/assets/NOTICES#L1106) con Apache 2.0. [Notifiche](../gioco/assets/NOTICES#L6155) e [fusi](../gioco/assets/NOTICES#L29757) riportano condizioni di redistribuzione. Senza un elenco bloccato delle versioni e gli avvisi iOS non si certifica la corrispondenza fra i pacchetti effettivi e il web.
- I caratteri [DM Sans](../apps/gioco/assets/caratteri/DMSans-OFL.txt) e [Cormorant Garamond](../apps/gioco/assets/caratteri/CormorantGaramond-OFL.txt) hanno i rispettivi testi OFL. Per i [vettori](../CREDITI.txt#L126) è indicata la provenienza. Per categorie, indizi, stagioni e relazioni occorre ricondurre ogni file alla fonte o confermarne la produzione interna.
- Le [prime attribuzioni](../CREDITI.txt#L2) includono ODbL e CC BY-SA. La [nota del dicembre 2026](../CREDITI.txt#L122) documenta rimozioni e il [filtro dei file](../.assetsignore) esclude diversi archivi. Non ho riutilizzato tali dati per nuovi contenuti. Prima di distribuire altro materiale verificare i file effettivamente inclusi.

## Registri da trattare come riservati

Controllo del codice, senza consultare registri reali.

- [Azioni amministrative](../worker.js#L750) · Soprannomi per regali, blocchi, eliminazioni, recupero password e ripristino. Anche i [cambi di ruolo](../worker.js#L7686) riportano il destinatario.
- [Eventi di gioco](../worker.js#L2246) · Gli avvii sono separati. Altri eventi possono includere nome di gioco, dispositivo e paese. I [rapporti di errore](../worker.js#L1945) includono messaggio e traccia tecnica.
- [Invii falliti](../worker.js#L221) e [recupero account](../worker.js#L3774) · Le risposte dei servizi esterni possono ripetere dettagli personali. Non ho riscontrato una stampa diretta dell’indirizzo del destinatario in queste righe.
- [Diagnostica](../worker.js#L6842) · Indirizzo del servizio e frammento di risposta possono includere dati inattesi. Per condividere un errore usare solo codice, orario e nome della funzione.
