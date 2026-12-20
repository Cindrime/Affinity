# Allusive · Registro del progetto

Questo registro distingue i lavori conclusi, le scelte già discusse e le proposte ancora da valutare. Prima di pianificare interventi controlla anche le modifiche successive alla revisione indicata, inclusi eventuali lavori di altri collaboratori.

**Ultima revisione del gioco verificata** · [c3a93d3f](https://github.com/Cindrime/Affinity/commit/c3a93d3f8b30572109dff5c92f7ca506c561d149) su `codex/allusive-consolidamento`, con base `4494cb4d`. I risultati qui sotto riguardano il ramo. La pubblicazione in produzione va verificata separatamente.

## Conclusi sul ramo di consolidamento

| Revisione | Lavoro concluso | Verifiche di riferimento |
| --- | --- | --- |
| `aea5f79b` | Riuniti Il Bivio, Testimone bugiardo, Intesa 2v2, Bluff in Battaglia, Asta delle parole TV e Daily di ieri. Integrati i comandi amministrativi. Conservati i controlli sulle mosse tardive e sui pareggi. | Varianti delle stanze, cinque casi Detective, archivio Daily, interruttori e accesso da PC. |
| `60ff0678` | Collegamento Party TV dall’app. Turni e rivincite, rientri, assegnazione dei ruoli a telefoni connessi, durate e pari merito. | Asta con TV e quattro telefoni simulati, dieci primi ex aequo a 1280 × 720, prove di disconnessione e rotazione. |
| `bdd416f1` | Avventura conserva tappe, stelle e sblocchi tra lingue e rotazioni del catalogo. Intruso usa i temi corretti nelle sei lingue. Catena mantiene visibile la parola iniziale sullo schermo piccolo. | Dizionari reali, cambio lingua e sostituzione di tappe. Un tema sotto dieci enigmi si nasconde temporaneamente. |
| `dd4a5b2b` | I due inviti del Daily aprono la partita corretta, anche dall’archivio entro 30 giorni. Gli extra valgono nello spareggio. Corretti gli accrediti mostrati nei tornei e i requisiti della Classificata. | Inviti datati e precedenti, annullamento degli aiuti, pari merito e limite di saldo. I vecchi client non comunicano gli extra, conteggiati come zero. |
| `c3a93d3f` | Primo enigma compatto con guida di Surrexi interamente leggibile sopra la tastiera. | Controllo della posizione del testo a 320 × 568 e 430 × 932. Confronto visivo web prima e dopo a 320 × 568. |

**Verifiche complessive del ciclo** · 328 test server superati. Nella suite Flutter estesa 857 test superati alla prima esecuzione e quattro superati alla ripetizione mirata. Verifiche aggiuntive sulla guida e sugli aiuti. Il confronto di `foto_test.dart` resta escluso perché mancano le immagini di riferimento. Prove web locali con dati di test. Nessuna prova termica su telefono fisico, nessuna build iOS.

## Interventi precedenti da tenere presenti

I riferimenti storici sono [anteprima app](https://github.com/Cindrime/Affinity/tree/e1e3235da37a0ca3446502d386985c625be82c38) e [Party TV](https://github.com/Cindrime/Affinity/tree/9792e853f611f5c781350120288edc997d1455e8). Verificare la presenza sul ramo corrente prima di parlare di regressione.

| Ambito già trattato | Risultato o decisione | Riferimenti storici |
| --- | --- | --- |
| Home e leggibilità | Home fissa, orbite allo sblocco, attività in Oggi, accessi in Modalità, tipografia compatta e aree di tocco accessibili. | `63c04a4c`, `0a1b5fcc`, `3fddc7e6`, `066d4615` |
| Ritmo della partita | Orbe, tastiera, indizi, tentativi, vibrazioni, suono, primo colpo e risultati. | `f46cca2e`, `d3043371`, `a7892b1b`, `418cf134` |
| Online | Inviti, rientri, abbandono, rivincite, rating, contributi 2v2 e podi. | `9b8ce8d1`, `07d44c2f`, `59713ce2`, `62ce7651` |
| Storie e modalità | Ripresa di Solo e Storie, capitoli, costellazioni, catalogo, identità visiva dei minigiochi. | `5af52087`, `923c9624`, `08f99d05` |
| Social e progressione | Profili, Club, posta, negozio, premi, trofei, collezioni e tornei. | `68e3f10c`, `9be4fa82`, `ac774a72` |
| Prestazioni | Riduzione del lavoro grafico, audio e di rete durante lettura, inattività e sospensione. | `4c9762e1`, `90ceb3cf` |
| Party TV | Serate tematiche, missioni private, tabellone, luci, conto alla rovescia, premiazione e Asta. | `6298599d`, `f9ac5e40`, `4016a837`, `9792e853` |

## Scelte e idee già discusse

- Evitare un’altra revisione generale di enigmi, grafica o dimensioni. Intervenire su casi specifici documentati. Il lavoro sulle affinità è affidato a Mira.
- Rispettare la gestione manuale degli interruttori commerciali. Il comportamento dei rivali è stato discusso separatamente.
- Sono già stati discussi il parlato preregistrato di Surrexi, la musica da servizi esterni, i modelli locali e una campagna più ampia. Tenerli distinti dagli interventi richiesti sull’esistente.
- Lavorare su un ramo separato, senza modificare `main`, avviare build iOS o effettuare rilasci in assenza di una nuova richiesta.

## Proposte già presentate, da valutare

Esame di `c3a93d3f`. Nessuna delle proposte seguenti è stata implementata in questo aggiornamento. Quando una voce viene completata, spostarla nella sezione dei lavori conclusi con riferimento alla modifica e alle prove.

| Caso | Riscontro | Risultato da verificare |
| --- | --- | --- |
| Ruota interrotta | [Il client](../apps/gioco/lib/schermate/ruota.dart) genera una chiave per giro e applica i premi locali dopo l’animazione. [Il server](../eco/utenti.js) riconosce le ripetizioni della stessa chiave. | Interrompere il gioco dopo l’addebito o perdere la risposta di rete. Alla riapertura completare lo stesso giro con un solo costo e un solo premio. |
| Bomba con telefono condiviso | [Il passaggio](../apps/gioco/lib/schermate/party.dart) mostra la risposta valida precedente. Anche la risposta esatta lascia attivo lo stesso enigma. | Tre giocatori ripetono la stessa parola. Una risposta già premiata non dà altri punti. Alla soluzione cambia l’enigma e la miccia continua. |
| Impostore in TV | [Il controllo](../eco/party_motore.js) confronta tutta la frase. Con soluzione «luna», la prova locale ha accettato «luna!» e «la luna piena». | Impedire che la soluzione compaia sul tabellone dentro una frase, accettare «lunatico» e impedire che il messaggio di errore suggerisca la risposta all’impostore. |
| Club multilingue | [Il telefono](../apps/gioco/lib/schermate/club.dart) propone gli enigmi dal proprio catalogo. [Il server](../worker.js) conserva gli identificativi ricevuti. | Due membri con cataloghi diversi devono poter completare l’enigma del Club e le tre tappe della Guerra nelle rispettive lingue, in qualunque ordine entrino. |
| Stelle personali | [La costellazione](../apps/gioco/lib/schermate/costellazione_personale.dart) cerca nel [registro delle ultime 150 partite](../apps/gioco/lib/servizi/dati.dart). Le scoperte ritirate dal catalogo diventano anonime. | Conservare per ogni futura prima vittoria parola, lingua, data, tentativi e indizi anche dopo rivincite, altre 151 partite e ritiro dell’enigma. Per il passato usare solo dati documentabili. |
| Catena del giorno tra amici | [La parola iniziale](../apps/gioco/lib/schermate/minigiochi.dart) dipende da data e catalogo locali. [Il salvataggio](../apps/gioco/lib/servizi/modi.dart) ricalcola il giorno a fine partita. La classifica usa il giorno di Roma. | Confrontare solo partenze equivalenti e mantenere il giorno di inizio anche se la partita supera mezzanotte. Provare due telefoni in fusi diversi e cataloghi diversi. |
