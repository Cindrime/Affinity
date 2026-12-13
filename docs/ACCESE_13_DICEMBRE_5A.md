# Le 22 funzioni accese il 13 dicembre

Apri **Admin → Impostazioni → Interruttori** e seleziona **Tutti**. Cerca il nome della prima colonna o copia il codice dell’ultima. Il campo cerca anche nelle descrizioni e ignora maiuscole e minuscole.

Per esempio, scrivi `bonus-orario` per trovare **Bonus monete a orario**. Controlla il nome, spegni il cursore e conferma se richiesto. Seleziona **Spenti** per verificare. Cancella la ricerca e torna a **Tutti** prima di cercare la prossima voce.

Ogni modifica vale per tutti e compare nel Registro azioni. Le tre attivazioni del 13 dicembre sono elencate qui sotto. Il cursore mostra lo stato attuale.

## Account e profilo

| Nome | Che cosa fa | Cerca |
|---|---|---|
| Domanda sull'età | Dopo tre partite chiede la fascia d’età per adattare il tono dei coach. | `funzioni.domanda_eta` |
| Avviso genitori nella registrazione | Ai minori di 14 anni suggerisce di chiedere a un genitore. | `funzioni.avviso_genitori` |
| Premi di valore solo con email confermata | Richiede la conferma dell’email per ricevere premi di valore. | `conferma-email.premiValore` |
| Promemoria per gli ospiti | Dopo alcune partite suggerisce di creare un account. | `promemoria-ospite` |
| Traguardi in posta | Invia un messaggio senza premi a 10, 50 e 100 partite. | `traguardi-posta` |
| Frase di stato | Offre 20 frasi per il profilo. | `stato-profilo` |
| Numero massimo di amici | Ferma le aggiunte al limite. Gli amici restano. | `limite-amici` |
| Numero massimo di membri del Club | Ferma i nuovi ingressi al limite. I membri restano. | `limite-club` |

## Partite ed eventi

| Nome | Che cosa fa | Cerca |
|---|---|---|
| Tornei per fuso orario | Nelle Americhe mostra le fasce Est, Ovest e Sud. | `fasce` |
| Calendario eventi | Mostra gli eventi abilitati nel calendario. | `eventi` |
| Badge automatici | Assegna il badge quando si raggiunge il traguardo. | `badge` |
| Sfida diretta dal link | Gli ospiti aprono subito l’enigma e saltano l’introduzione. | `sfida-diretta` |
| Reazioni dopo la sfida | Consente una reazione per sfida conclusa tra amici. | `reazioni-sfide` |
| Archivio stagioni | Mostra i primi dieci delle stagioni passate. | `archivio-stagioni` |
| Caso della settimana | Ogni lunedì mette in evidenza un caso Detective approvato. | `caso-settimana` |
| Bonus monete a orario | Moltiplica le monete nella fascia scelta, entro il limite giornaliero. | `bonus-orario` |

## Contenuti e assistenza

| Nome | Che cosa fa | Cerca |
|---|---|---|
| Bozze automatiche delle espansioni | Prepara una bozza quando ci sono abbastanza enigmi. | `espansioni.auto` |
| Consigli durante il caricamento | Offre 30 consigli in sei lingue. | `consigli-caricamento` |
| Annuncio del giorno | Mostra il messaggio in Home nelle date scelte. | `annuncio-giorno` |
| Categorie dei pareri | Filtra i pareri per idea, errore, enigma o altro. | `categorie-pareri` |
| Novità dell’app | Elenca le ultime cinque novità e le rispettive versioni. | `novita-app` |
| Allarme errori | Avvisa nel pannello quando gli errori superano la soglia oraria. | `allarme-errori` |

[Elenco di riferimento](../eco/interruttori.js#L246-L286) · [Ricerca nel pannello](../apps/gioco/lib/schermate/admin_interruttori.dart#L139-L151)
