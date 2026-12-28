# Sei mesi di monete e progressione

Prova locale, riproducibile dalla radice con Node 24. Eseguire `node --import ./test/registra.mjs test/economia_180.test.mjs` per vedere anche i dati delle singole simulazioni.

## Che cosa misura

25.920 partite simulate in sei percorsi da 180 giorni, a partire dal 1° gennaio 2027. Il test chiama direttamente `partitaEsito` e `movimento` del servizio, con registro e account in memoria. Le formule di punti, monete, bonus, limiti e prezzi sono quelle del ramo. Il passaggio di livello riproduce la regola di Flutter, 400 XP per livello, fino al 99. Il test verifica i saldi a ogni movimento.

Due ipotesi estreme, con identica sequenza di vittorie per ciascun profilo.

- **Ciclo**. Si ruotano in ordine tutti i 392 ID del catalogo base incluso. Una nuova vittoria sulla stessa soluzione non paga nuovamente monete partita o XP. Questa prova isola il riuso degli ID, senza simulare la scelta quotidiana degli enigmi.
- **Ricambio**. Ogni partita ha un nuovo ID sintetico. Serve a isolare il tetto giornaliero anche disponendo di enigmi sempre nuovi.

Non è stata letta la produzione. Il catalogo online, i tassi di vittoria dei giocatori, il loro interesse e i prezzi impostati dal titolare possono differire.

| Profilo simulato | Partite al giorno | Probabilità di vittoria | Tentativi | Indizi |
|---|---:|---:|---:|---:|
| Occasionale | 2 | 55% | 12 | 4 |
| Abituale | 20 | 75% | 7 | 3 |
| Esperto | 50 | 90% | 4 | 2 |

Ogni profilo parte con 120 monete e riceve il benvenuto una volta. Si riscuote ogni giorno l'accesso e la prima partita vale come Daily. Si compra il pacchetto da tre gettoni ogni sette giorni, per una spesa simulata di 1.875 monete in 25 acquisti. Si ipotizzano gettoni messi da parte, partite di un minuto, nessun extra, annuncio, evento, missione, torneo, acquisto in euro o altra fonte di monete. Ogni profilo usa il seme 73. Questa scelta consente di confrontare le regole mantenendo invariati gli esiti.

## Risultati

| Profilo | Catalogo | Giorno in cui si raggiungono 500 monete | Saldo a 30 giorni | Premi partita in 180 giorni | Altri premi | Saldo a 180 giorni | Livello finale |
|---|---|---:|---:|---:|---:|---:|---:|
| Occasionale | Entrambi | 7 | 1.745 | 3.990 | 8.685 | 10.920 | 15 |
| Abituale | Ciclo | 2 | 9.147 | 9.016 | 10.565 | 17.826 | 51 |
| Abituale | Ricambio | 2 | 12.081 | 62.652 | 10.905 | 71.802 | 99 al giorno 50 |
| Esperto | Ciclo | 1 | 8.010 | 5.840 | 11.575 | 15.660 | 75 |
| Esperto | Ricambio | 1 | 20.340 | 108.000 | 11.745 | 117.990 | 99 al giorno 12 |

La soglia 500 è il prezzo di riferimento per una grande espansione. Si misura la prima disponibilità, senza simulare l'acquisto.

**Effetto del tetto.** Nel ciclo, l'esperto esaurisce rapidamente i primi premi. Raggiunge il limite di 600 monete partita in otto giornate e le soluzioni che portano XP oltre il limite non sono più premiabili in seguito. Rispetto al valore teorico di quelle prime soluzioni, il tetto esclude 4.352 monete. L'esperto termina con 2.166 monete in meno dell'abituale, pur avendo più XP. Con ricambio continuo raggiunge il tetto tutti i giorni. La differenza fra i due scenari dipende fortemente dalla disponibilità di contenuti.

**Decisione.** Prima di cambiare prezzi o soglie conviene misurare quanti giocatori raggiungono il limite e quali acquisti effettuano davvero. La simulazione non misura la spesa volontaria. Nell'app il riepilogo usa ora gli importi delle ricevute già richieste, con una stima se mancano, e rispetta il bonus Daily impostato. Il passaggio da 40 a 75 monete nel listino di prova portava a 35 monete di scarto nel riepilogo locale. Ora lo scarto è zero e lo stesso Daily non premia due volte. Prove Flutter in `test/listino_daily_test.dart`. Nessun prezzo, interruttore commerciale, premio o limite del server è stato cambiato.
