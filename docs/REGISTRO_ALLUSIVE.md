# Allusive · Registro del progetto

Questo registro distingue i lavori conclusi, le scelte già discusse e le proposte ancora da valutare. Prima di pianificare interventi controlla anche le modifiche successive alla revisione indicata, inclusi eventuali lavori di altri collaboratori.

**Precedente revisione del gioco verificata** · [249e64aa](https://github.com/Cindrime/Affinity/commit/249e64aa42bd26653dd51848440dcbc083880862) su `codex/allusive-consolidamento`, con base `4494cb4d`. I risultati qui sotto riguardano il ramo. La pubblicazione in produzione va verificata separatamente.

## Concetti per Mira · ramo codex/allusive-spiegazioni

A partire da `f3927c84`, [15.000 concetti](../strumenti/enigmi_nuovi/CONCETTI.md) con 90.000 forme in sei lingue, significato italiano, 28 categorie, difficoltà stimata e 750 lotti da 20. L'esportatore offline W1 privilegia le 5.751 schede con copertura lessicale completa, di cui 2.619 per intero in tutte le lingue. Le 9.249 in riserva richiedono un'opzione esplicita. Per 3.589 la sola lacuna riguarda il tedesco.

Il generatore V3 utilizza il senso nelle nuove schede, controlla le soluzioni e isola le alternative fra tentativi. Verificati lettura integrale, esclusioni locali, vocabolari, bilanciamento, importazione simulata e cartelle di prova. Restano da validare la resa del modello e le traduzioni sul campo. Nessun avvio GPU, intervento sulle affinità, importazione in produzione o rilascio del gioco.

## Spiegazioni degli indizi · ramo codex/allusive-spiegazioni

Partenza da `475cba89`. Riesame di 24.810 coppie indizio–spiegazione in sei lingue. Le 392 schede incluse e le 407 approvate condividono due ID. Si aggiungono 30 schede riservate a espansioni e tornei. Sono state modificate 10.647 spiegazioni su 823 degli 827 ID distinti. Il conteggio esclude le copie. Il confronto strutturale dei cinque JSON conferma che sono cambiate soltanto stringhe negli array `spiegazioni`.

| Lingua | Spiegazioni cambiate | Schede interessate |
| --- | ---: | ---: |
| it | 1.226 | 605 |
| en | 2.004 | 752 |
| fr | 2.058 | 742 |
| de | 2.001 | 778 |
| es | 1.563 | 650 |
| pt | 1.795 | 751 |

Per Natale (`aehtra-498`) si spiegano attesa, luminarie, doni, presepe e data della celebrazione in varie comunità cristiane. Per il peso sulla Luna si distingue la forza dalla massa. I controlli lessicali aiutano a individuare copie e testi incompleti. Il giudizio sul nesso tra indizio e risposta rimane editoriale.

Prove locali superate sul catalogo, sulle traduzioni e sul cambio di lingua in modalità diverse (63 casi Node nei file `eco/testi_approvati.test.mjs`, `test/spiegazioni_multilingue.test.mjs`, `test/traduzioni_enigmi.test.mjs` e `test/qa_catalogo_modalita_lingue.test.mjs`). Altre 12 prove Flutter in `spiegazioni_risultato_test.dart` aprono il pannello finale in sei lingue a 320×568 e 430×932 con tre indizi usati e due non visti.

Restano escluse le bozze, gli scarti, le decisioni amministrative successive e i dati privati presenti solo sul server. Restano valide le precedenze previste da `testoGioco` e `testoRiservato`. Nessun intervento sull’affinità o in produzione. Nessuna build iOS.

## Prove del primo mese · ramo codex/allusive-spiegazioni

Dopo [996b3213](https://github.com/Cindrime/Affinity/commit/996b321338260edd1e1b024436f80232f66d9471) sono state corrette le categorie e i temi dopo il cambio di lingua, le forme dichiarate con trattini o cifre, la rotazione a catalogo esaurito e l’esclusione delle schede sospese in Avventura, nei minigiochi e nelle Costellazioni. Sul telefono compatto il campo e i comandi restano sopra la tastiera e il titolo di vittoria è leggibile. Corretto il supporto degli interruttori nel pannello pubblicità.

[Rapporto con risultati, metodo e limiti](QA_MARATONA_ALLUSIVE.md) · [827 ID](qa_spiegazioni/schede.tsv) · [540 giornate](qa_spiegazioni/giornate.tsv) · [128 viste e stati in due formati](qa_spiegazioni/viste.tsv).

Sul [commit 66b6aa43](https://github.com/Cindrime/Affinity/commit/66b6aa4303c14c7c9ee5b657c0fd614bc6463e60) sono passati 940 test Flutter, con il confronto fotografico eseguito a parte. Tutti i 319 file Node in `test` hanno avuto esito positivo tra prove iniziali e ripetizioni.

22.184 partite simulate locali, fra cui 18 profili da 20 partite al giorno per 30 giorni e 20 partite in stanze con quattro giocatori simulati. L’ultimo enigma nuovo compare il giorno 7 nella scelta automatica con soli contenuti inclusi e il giorno 26 o 27 nell’ipotesi con le schede approvate locali. Restano documentati dubbi su varianti, quattordici temi e una sottocategoria, tre casi linguistici senza percentuale locale e la mancanza del riferimento fotografico `foto/00_intro.png`. Nessuna operazione sul servizio in produzione, build iOS o modifica ai dati di Mira.

## Conclusi sul ramo di consolidamento

| Revisione | Lavoro concluso | Verifiche di riferimento |
| --- | --- | --- |
| `aea5f79b` | Riuniti Il Bivio, Testimone bugiardo, Intesa 2v2, Bluff in Battaglia, Asta delle parole TV e Daily di ieri. Integrati i comandi amministrativi. Conservati i controlli sulle mosse tardive e sui pareggi. | Varianti delle stanze, cinque casi Detective, archivio Daily, interruttori e accesso da PC. |
| `60ff0678` | Collegamento Party TV dall’app. Turni e rivincite, rientri, assegnazione dei ruoli a telefoni connessi, durate e pari merito. | Asta con TV e quattro telefoni simulati, dieci primi ex aequo a 1280 × 720, prove di disconnessione e rotazione. |
| `bdd416f1` | Avventura conserva tappe, stelle e sblocchi tra lingue e rotazioni del catalogo. Intruso usa i temi corretti nelle sei lingue. Catena mantiene visibile la parola iniziale sullo schermo piccolo. | Dizionari reali, cambio lingua e sostituzione di tappe. Un tema sotto dieci enigmi si nasconde temporaneamente. |
| `dd4a5b2b` | I due inviti del Daily aprono la partita corretta, anche dall’archivio entro 30 giorni. Gli extra valgono nello spareggio. Corretti gli accrediti mostrati nei tornei e i requisiti della Classificata. | Inviti datati e precedenti, annullamento degli aiuti, pari merito e limite di saldo. I vecchi client non comunicano gli extra, conteggiati come zero. |
| `c3a93d3f` | Primo enigma compatto con guida di Surrexi interamente leggibile sopra la tastiera. | Controllo della posizione del testo a 320 × 568 e 430 × 932. Confronto visivo web prima e dopo a 320 × 568. |

**Verifiche fino a c3a93d3f** · 328 test server superati. Nella suite Flutter estesa 857 test superati alla prima esecuzione e quattro superati alla ripetizione mirata. Verifiche aggiuntive sulla guida e sugli aiuti. Il confronto di `foto_test.dart` resta escluso perché mancano le immagini di riferimento. Prove web locali con dati di test. Nessuna prova termica su telefono fisico, nessuna build iOS.

## Sei interventi sull’esistente completati dopo il primo registro

| Revisione | Lavoro concluso | Verifiche e limiti |
| --- | --- | --- |
| [f7bcb627](https://github.com/Cindrime/Affinity/commit/f7bcb627ca0a84e073b06b45c307a4581e464a9f) | **Bomba su un solo telefono**. Il passaggio nasconde l’ultima risposta. Una parola già premiata, anche corretta automaticamente, non rende altri punti. La soluzione cambia l’enigma a miccia accesa. | Tre giocatori, risposte in ritardo, catalogo esaurito e soluzione svelata allo scoppio. [Prove Bomba](../apps/gioco/test/bomba_passaggi_test.dart). |
| [f7bcb627](https://github.com/Cindrime/Affinity/commit/f7bcb627ca0a84e073b06b45c307a4581e464a9f) | **Impostore in TV**. La soluzione e le sue varianti restano fuori dalle associazioni pubbliche. L’impostore può correggere il testo senza ricevere conferme sulla parola segreta. | «La luna piena!» viene nascosta e «lunatico» rimane visibile. Verificati voto, ultima possibilità, rientro e rivelazione. [Prove Impostore](../test/party_impostore.test.mjs). |
| [76f749bd](https://github.com/Cindrime/Affinity/commit/76f749bdae71e3cded2b2f704a4ce6c6f784de9c) | **Club multilingue**. Il server assegna l’enigma comune e le tre tappe della Guerra. Il telefono può ricevere la scheda nella lingua scelta anche se manca in locale. | Sei lingue, ordini di ingresso invertiti, esiti contemporanei e duplicati. Gli ID già assegnati conservano i contributi. Per un vecchio ID senza traduzione né copia locale compare un avviso. [Prove Club](../test/club_lingue.test.mjs). |
| [76f749bd](https://github.com/Cindrime/Affinity/commit/76f749bdae71e3cded2b2f704a4ce6c6f784de9c) | **Catena del giorno**. Data di Roma e partenza restano fissate all’inizio della partita. La classifica confronta gli amici solo sulla stessa sfida. | Provate 68 partenze in sei dizionari con almeno tre continuazioni ciascuna, cambio di fuso e mezzanotte. Se manca la partenza si gioca liberamente fuori classifica. I risultati precedenti restano separati. [Prove Catena](../apps/gioco/test/catena_giorno_test.dart). |
| [aae35cf9](https://github.com/Cindrime/Affinity/commit/aae35cf9446fc586f4ae826fd0111a68e06fb49a) | **Ruota interrotta**. Premio e ricevuta vengono salvati prima dell’animazione. Dopo una risposta persa il telefono verifica lo stesso giro e lo stesso profilo. | Interruzione, saldo insufficiente, richiesta tardiva, cambio di profilo e recuperi ripetuti. Il recupero richiede che il dispositivo conservi la chiave. [Prove app](../apps/gioco/test/ruota_recupero_test.dart) e [server](../test/ruota_recupero.test.mjs). |
| [aae35cf9](https://github.com/Cindrime/Affinity/commit/aae35cf9446fc586f4ae826fd0111a68e06fb49a) | **Stelle personali**. Conservati parola, lingua, data, tentativi e indizi della prima vittoria per enigma. | Rivincita, altre 151 partite, enigma ritirato e unione di salvataggi del profilo. Per le vecchie partite si indica la vittoria documentabile senza attribuirle un primato incerto. [Prove Stelle](../apps/gioco/test/stelle_personali_test.dart). |
| [249e64aa](https://github.com/Cindrime/Affinity/commit/249e64aa42bd26653dd51848440dcbc083880862) | **Testi**. Aggiunti otto messaggi in inglese, francese, spagnolo, portoghese e tedesco. | Controllate le 23 chiavi di traduzione interessate e i segnaposti in tutti e cinque i file. |

**Verifiche del ciclo** · Superati 278 test Node e 184 test Flutter selezionati. Analisi Dart senza errori, con otto avvisi preesistenti nella Home e segnalazioni informative. Compilazione web locale e controllo in Chromium a 320 × 568 e 430 × 932. Verificato Impostore con dieci partecipanti simulati, tabellone a 1280 × 720 e telefono a 320 × 568. Nessuna prova fisica, build iOS o pubblicazione.

**Ordine di rilascio** · Aggiornare prima il Worker e poi l’app. Il client usa la nuova richiesta per le tappe della Guerra. Se il vecchio server non riconosce la verifica della Ruota, il telefono tiene in sospeso la ricevuta e blocca altri giri. I client precedenti continuano a comunicare gli esiti di Guerra senza inviare la parola.

## Edizione Celestial portata nell’app (21/12/2026, Claude)

Richiesta di Andrei (20/12): portare su TestFlight il prototipo `celestial-edition/` del ramo `codex/allusive-celestial-edition`. Il prototipo resta sul suo ramo e non entra nel gioco; nell’app si rifanno le schermate in Flutter con i servizi veri.

| Ambito | Lavoro concluso | Verifiche e limiti |
| --- | --- | --- |
| Home | Sala dell’osservatorio (`assets/grafica/celeste/home.webp`), nucleo «Gioca» con comete, scelta dorata Classica/Classificata, «Oggi» con l’aurora, Storie e grado in alto. Con un orbe del negozio, durante la cerimonia della Classificata o col telefono girato resta la Home con l’orbe. Interruttore `funzioni.celestial` (acceso). | `test/home_celeste_test.dart` a 430 × 932, 390 × 844 e 320 × 568, testo al 130%, italiano e tedesco. Le prove della Home con l’orbe spengono la sala in `test/flutter_test_config.dart`. |
| Stile comune | Pannelli notte, pulsante d’oro, testate con il filetto dorato e i pulsanti tondi, riquadri delle destinazioni a tutta immagine. | Prove esistenti di Modalità, Competizioni e Daily. |
| Modalità | Daily, Storie, Minigiochi, La Cittadella, Altri modi di giocare, Archivio Daily. | Confronto con `web/studio/viste/modalita.jpg`. |
| Partita | Sfera fino a 200 punti al centro dello spazio libero, indizio in serif con «Indizio n di totale». | `test/schermo_test.dart` sui cinque formati. |
| Fine partita | Parola grande col cielo, frase di esito. | Prove di Classica, Daily e flusso offline. |
| Shop | Vetrina dell’orbe da sfogliare con Acquista o Usa. | Prova nel browser. |

**Restano da portare** · Oggi come pagina, Storie con la copertina in evidenza, Profilo, Club, Party, Detective e Laboratorio nella forma del prototipo. Le tracce «Studio Allusive» del prototipo non entrano finché non se ne conosce la provenienza.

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
