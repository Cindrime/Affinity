# Sei mesi di monete e progressione

Prova locale, riproducibile dalla radice con Node 24. Eseguire `node --import ./test/registra.mjs test/economia_180.test.mjs` per vedere anche i dati delle singole simulazioni. I casi limite si riproducono con `node --import ./test/registra.mjs test/recupero_premi.test.mjs`.

## Che cosa misura

51.840 partite simulate in sei percorsi da 180 giorni, ciascuno ripetuto a recupero spento e acceso, a partire dal 1° gennaio 2027. Il test chiama direttamente `partitaEsito` e `movimento` del servizio, con registro e account in memoria. Le formule di punti, monete, bonus, limiti e prezzi sono quelle del ramo. Il passaggio di livello riproduce la regola di Flutter, 400 XP per livello, fino al 99. Il test verifica i saldi a ogni movimento.

Due ipotesi estreme, con identica sequenza di vittorie per ciascun profilo.

- **Ciclo**. Si ruotano in ordine tutti i 392 ID del catalogo base incluso. Ogni enigma matura monete e XP una sola volta. Questa prova isola il riuso degli ID, senza simulare la scelta quotidiana degli enigmi.
- **Ricambio**. Ogni partita ha un nuovo ID sintetico che la Raccolta simulata conferma come approvato. Serve a isolare il tetto giornaliero anche disponendo di enigmi sempre nuovi.

Non è stata letta la produzione. Il catalogo online, i tassi di vittoria dei giocatori, il loro interesse e i prezzi impostati dal titolare possono differire.

| Profilo simulato | Partite al giorno | Probabilità di vittoria | Tentativi | Indizi |
|---|---:|---:|---:|---:|
| Occasionale | 2 | 55% | 12 | 4 |
| Abituale | 20 | 75% | 7 | 3 |
| Esperto | 50 | 90% | 4 | 2 |

Ogni profilo parte con 120 monete e riceve il benvenuto una volta. Si riscuote ogni giorno l'accesso e la prima partita vale come Daily. Si compra il pacchetto da tre gettoni ogni sette giorni, per una spesa simulata di 1.875 monete in 25 acquisti. Si ipotizzano gettoni messi da parte, partite di un minuto, nessun extra, annuncio, evento, missione, torneo, acquisto in euro o altra fonte di monete. Ogni profilo usa il seme 73. Questa scelta consente di confrontare le regole mantenendo invariati gli esiti.

## Risultati a recupero spento

| Profilo | Catalogo | Giorno in cui si raggiungono 500 monete | Saldo a 30 giorni | Premi partita in 180 giorni | Altri premi | Saldo a 180 giorni | Livello finale |
|---|---|---:|---:|---:|---:|---:|---:|
| Occasionale | Entrambi | 7 | 1.745 | 3.990 | 8.685 | 10.920 | 15 |
| Abituale | Ciclo | 2 | 9.147 | 9.016 | 10.565 | 17.826 | 51 |
| Abituale | Ricambio | 2 | 12.081 | 62.652 | 10.905 | 71.802 | 99 al giorno 50 |
| Esperto | Ciclo | 1 | 8.010 | 5.840 | 11.575 | 15.660 | 75 |
| Esperto | Ricambio | 1 | 20.340 | 108.000 | 11.745 | 117.990 | 99 al giorno 12 |

La soglia 500 è il prezzo di riferimento per una grande espansione. Si misura la prima disponibilità, senza simulare l'acquisto.

**Effetto del tetto.** Nel ciclo, l'esperto esaurisce rapidamente i primi premi. Raggiunge il limite di 600 monete partita in otto giornate e le soluzioni che portano XP oltre il limite non sono più premiabili in seguito. Rispetto al valore teorico di quelle prime soluzioni, il tetto esclude 4.352 monete. L'esperto termina con 2.166 monete in meno dell'abituale, pur avendo più XP. Con ricambio continuo raggiunge il tetto tutti i giorni. La differenza fra i due scenari dipende fortemente dalla disponibilità di contenuti.

## Recupero dei premi sul ramo dopo `8309915c`

Con `funzioni.recupero_premi` acceso, il server conserva la parte di una prima soluzione che eccede le 600 monete giornaliere nelle prime 60 partite. Alla mezzanotte italiana diventa recuperabile vincendo su un enigma già risolto. Si può riscuotere una volta per enigma al giorno, fino al valore base della vittoria, con un massimo complessivo di 60 monete recuperate al giorno **compreso nelle 600**. La scelta di destinare al recupero al massimo un decimo del tetto limita lo spazio occupato prima di eventuali nuove soluzioni. Se la nuova soluzione eccede il tetto, anche la sua quota eccedente viene accantonata.

Il recupero non assegna XP e non applica una seconda volta i moltiplicatori. L'importo in attesa resta separato dal saldo spendibile. Il server calcola le quote e verifica gli ID nel catalogo incluso o, per gli ID dinamici, nella Raccolta. Le partite appena iniziate e chiuse in meno di tre secondi, quelle perse e le partite oltre la sessantesima della giornata non maturano né sbloccano credito differito. Le protezioni del saldo massimo restano operative. Se l'interruttore viene spento, il residuo resta sul conto e non cambiano gli accrediti ordinari. Nessuna ricostruzione retroattiva degli importi esclusi in passato.

| Profilo e catalogo | Saldo a 30 giorni | Saldo a 180 giorni | Accantonate | Recuperate | In attesa |
|---|---:|---:|---:|---:|---:|
| Occasionale, entrambi | 1.745 | 10.920 | 0 | 0 | 0 |
| Abituale, ciclo | 9.147 | 17.826 | 0 | 0 | 0 |
| Abituale, ricambio | 12.081 | 71.802 | 0 | 0 | 0 |
| Esperto, ciclo | 9.330 | 20.012 | 4.352 | 4.352 | 0 |
| Esperto, ricambio | 20.340 | 117.990 | 103.380 | 0 | 103.380 |

Nel ciclo, l'esperto recupera tutto al giorno 81. Il suo saldo supera quello dell'abituale di 2.186 monete, a parità di XP con la prova precedente. Al giorno 30 era ancora sotto nella prova a recupero spento. Con ricambio infinito non ci sono rivincite e il saldo spendibile resta identico, anche se il profilo esperto accumula un credito elevato. È un limite del meccanismo per chi gioca solo contenuti nuovi. Prima di ritoccare il rapporto di recupero conviene misurare la quota reale di rivincite vinte e il residuo nel tempo.

**Ricevuta e verifiche.** `monete` include l'eventuale quota recuperata. I campi facoltativi `accantonate`, `recuperate` e `daRecuperare` descrivono rispettivamente l'accantonamento della partita, la parte recuperata e il residuo. Saldo, movimento, chiave di partita, prima soluzione e limiti vengono aggiornati in una transazione. La verifica della Raccolta avviene fuori dalla transazione, prima di ogni scrittura, e l'esito temporaneamente indisponibile consente di riprovare con la stessa chiave.

Le prove comprendono due invii concorrenti, ripetizioni, prima soluzione parzialmente premiata, guasto in transazione, cambio dell'ora legale, ID inventati, account distinti, cancellazione e interruttore spento. L'ID verificato identifica un contenuto esistente. Il protocollo di partita continua a usare tentativi, indizi, esito e durata riferiti dal dispositivo. Queste prove non misurano il comportamento reale e non sostituiscono la verifica delle partite sul server.

Restano invariati prezzi, importi di base e soglie precedenti. Il riepilogo usa le ricevute già richieste, con una stima se mancano, e rispetta il bonus Daily impostato. Il passaggio da 40 a 75 monete nel listino di prova portava a 35 monete di scarto nel riepilogo locale. Ora lo scarto è zero e lo stesso Daily non premia due volte. Prove Flutter in `test/listino_daily_test.dart`.
