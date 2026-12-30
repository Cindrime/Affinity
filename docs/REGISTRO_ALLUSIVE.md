# Allusive · Registro del progetto

Questo registro distingue i lavori conclusi, le scelte già discusse e le proposte ancora da valutare. Prima di pianificare interventi controlla anche le modifiche successive alla revisione indicata, inclusi eventuali lavori di altri collaboratori.

**Precedente revisione del gioco verificata** · [249e64aa](https://github.com/Cindrime/Affinity/commit/249e64aa42bd26653dd51848440dcbc083880862) su `allusive-consolidamento`, con base `4494cb4d`. I risultati qui sotto riguardano il ramo. La pubblicazione in produzione va verificata separatamente.


## Candidato unico 1.26.4 · 30 dicembre 2026

**Ramo** `codex/allusive-1.26.4-rc`. Include la linea di Claude fino a `7e5da878`, il ramo `codex/allusive-collezione-3d` fino a `0621e4d4` e la linea R15 `45ed0c76` con i successivi aggiornamenti web. Conservati dizionario esteso, composti, Party, economia, punteggi e posizione a fine partita. I 160 modelli restano disponibili per le scene. Rotazione manuale dalla Galleria amministrativa. Il cubo dello Shop sparisce nella nuova app dopo l’aggiornamento. Il JavaScript pubblicato in `gioco/` resta quello della base web fino alla prossima distribuzione.

**Worker** `72fe0cd2`. La Lega accetta una sola vittoria settimanale per enigma verificato anche quando cambia la lingua o la grafia. Rimane il controllo per parola e vengono lette le soluzioni già registrate nella settimana. Per esempio, con un solo tentativo e un indizio su p006, «buconero», «buco nero» e «schwarzes Loch» portano complessivamente 72 punti. Nessun ricalcolo retroattivo. La verifica in sola lettura ha trovato online la versione Cloudflare 646 `f3710e3c-b67b-4aa2-947a-f3f56c81d34c` (stessa impronta JS della 645), con Lega e servizio R15. La protezione aggiuntiva resta da distribuire. Nessuna modifica alle affinità di Mira o agli interruttori remoti.

**Prove server e motore**. In esecuzioni complementari, 1.259 test Node, gli 8 test delle tabelle Mira e il nuovo test di sei settimane, tutti superati. Ripristinate nella copia di prova le risorse grafiche, la documentazione admin, le tabelle e gli import necessari. Superati anche 114 test del motore Dart. Con il catalogo di riferimento della 1.26.3 verificati 392 risultati per ciascuna delle sei lingue, 120 partite e 240 reinvii. Due simulazioni da 5.040 partite di Lega in sei lingue. La seconda copre anche il cambio di mese a metà settimana ed è ripetibile con `node --import ./test/registra.mjs --test test/lega_sei_settimane.test.mjs`. Verificati 1.208 duelli e 1.200 esiti Daily con reinvii. Tutti gli account sono di prova.

**Scheda App Store** `2d73ca80`. Il workflow manuale [pubblica-store](../.github/workflows/pubblica-store.yml) usa [Stellare](../apps/gioco/app_store/stellare/README.md). Verificati 60 JPEG da 1320 × 2868 e 6 MP4 H.264 con audio AAC da 20 secondi, 80 schermate preparate per 8 localizzazioni con il duello al sesto posto. Superati 19 test offline e simulati i due percorsi di trasferimento. La sola verifica locale esclude entrambe le build. Nessun accesso in scrittura ad Apple o alla produzione, nessuna compilazione iOS. Da confermare con la bozza effettiva disponibilità delle lingue, conversione Apple, ordine e copertine.

**Flutter**. Su 366 file della suite generale, 1.261 prove superate insieme e una sullo splash superata al secondo passaggio dopo aver incluso il JPEG originale di avvio nella copia temporanea. Ripetuti anche 52 test sulla fusione con il client web e 13 su avvio, schermo e sessione lunga, in parte sovrapposti. Shop e anteprima di Sole d’oro a 320 × 568 e 430 × 932. Nelle due ore virtuali nessun ticker residuo. Temperatura del dispositivo fisico non misurata. Analisi Dart di lib e test senza errori, con 13 avvisi preesistenti. Il confronto aggiuntivo di `foto_test.dart` resta bloccato perché manca `test/foto/00_intro.png`. Nessun riferimento sostituito. Nella copia temporanea, la generazione della vecchia galleria ha riprodotto anche il problema di navigazione alla riga 130 descritto sotto. Il caricatore Stellare legge materiali già pronti ed è indipendente da quel percorso.

**Browser**. Compilazione Flutter Web locale della versione 1.26.4+400. In Chromium a 390 × 844 e 1280 × 800 superati ingresso ospite, tentativo con risposta simulata, indizio, soluzione, Home e riapertura. Confermati un solo caricamento dei dati dell’enigma e la migrazione ospite da IndexedDB. Nessuna pubblicazione della build web.

## Prove delle schermate di Allusive · 30 dicembre 2026

Su richiesta del proprietario, esaminati i nove errori della [galleria Flutter](https://github.com/Cindrime/Affinity/actions/runs/52843472393/job/163582739454). Nelle due Home la prova abilita la chat nel contesto di test e apre il ritratto di Mira tramite l'etichetta accessibile. Per le cinque sezioni del Club controlla la voce selezionata della barra attuale. Per ShopMonete simula i guadagni attivi e distingue Plus dalla chat. Il ritorno al Club dall'accesso scorre fino al pulsante prima di verificarne la raggiungibilità. Nessuna modifica alle impostazioni degli utenti o alla disponibilità reale dei servizi. [Riesecuzione su d76432ac](https://github.com/Cindrime/Affinity/actions/runs/52845660432/job/163590197169) superata per tutti gli 87 casi a 390×844 e di nuovo a 320×690. Tra questi figurano i nove casi segnalati. Superati anche 114 test del motore, 115 dell'app, le [prove in Chrome](https://github.com/Cindrime/Affinity/actions/runs/52845660471) e le verifiche locali R15. Il passaggio separato del percorso fotografico iPhone resta in errore in `test/foto_test.dart:130`. Cerca la tastiera per scrivere «bicchiere» prima della scelta dell'accesso. Il tutorial attuale segue la scelta di un ospite nuovo e usa «spiaggia». Il profilo di prova ha già 16 partite. Il percorso fotografico non fa parte degli 87 casi e non è stato modificato.

Nel candidato `codex/allusive-1.26.4-rc` le nove interazioni sono state riprovate a 390 e 320 punti. Superati entrambi i gruppi, 18 prove. Catture temporanee prodotte con il comando di generazione della galleria, senza confronto storico o sostituzione di riferimenti nel repository.

## Affinità R15 nel browser · 30 dicembre 2026

Il proprietario chiede lo stesso collegamento di iOS nel gioco web. Il client Flutter chiedeva le righe per enigma solo su piattaforme native. Ora anche il browser usa il servizio del proprio dominio in it, en, es, pt, fr e de. Conserva le righe in memoria per lingua ed enigma. La prima valutazione web può attendere la richiesta in corso fino a 1,5 secondi. Poi rimane disponibile il motore locale. Invariati il percorso nativo e la precedenza dei voti di Mira.

Aggiunta alla prova Chromium una riga di controllo per verificare la percentuale a schermo e l'assenza di doppie richieste. Prima della modifica, il controllo dell'API in produzione ha trovato tutte le 600 parole campionate in 30 righe, con 393 punteggi uguali a R15 e 207 differenti. Questi numeri riguardano il server. Anche la partita guidata e le prove che passano da Allenamento caricano la riga in anticipo sul web. Per il tutorial fuori catalogo resta il calcolo dai vettori se la riga è assente. La prima prova in Chrome ha rilevato la percentuale locale nella partita guidata, da cui la correzione in Allenamento. Aggiunto un controllo server dell'isolamento tra le sei lingue e allineato l'inventario degli interruttori. Pubblicazione verificata su cindrime.eu con il client compilato [1d88b590](https://github.com/Cindrime/Affinity/commit/1d88b590ae8fd8e3803365c9aff5765eb6f6f367).

**Verifiche web.** Chrome con sei profili ospite, selezionando lo stesso enigma di catalogo solo nel contesto di prova. Il servizio di affinità ha risposto dal dominio pubblico senza simulazione. In ciascuna lingua il valore a schermo di un tentativo reale coincideva al centesimo con il punteggio R15 in D1, una richiesta per enigma. In italiano la prima apertura aveva mostrato il tutorial predefinito e la prova è stata ripetuta selezionando l'enigma del catalogo. Superate le [prove browser](https://github.com/Cindrime/Affinity/actions/runs/52843472428) a due dimensioni e le [1.264 prove server](https://github.com/Cindrime/Affinity/actions/runs/52843821056). Il lavoro separato di generazione delle schermate Flutter ha riportato nove errori su Home, negozio, club e social. Nessuna nuova release iOS o richiesta di calcolo al PC. Per conservare la produzione al deploy automatico, riportate sul codice di main le sole modifiche server e i relativi test di af47734f già in esercizio per classifiche e Lega.

## Affinità R15 dal PC · 30 dicembre 2026

Richiesta del proprietario. Il server usa le nuove stime per lingua e soluzione nelle righe online degli enigmi. Ordine di precedenza da Mira a R15 alle stime statiche. Interruttore «Affinità R15 dal PC» sotto Affinità stimate. Il servizio privato restituisce solo parole singole e centesimi. Esclusi cronologia, soluzioni e benchmark dalla risposta al gioco. In assenza del servizio, con errore o dopo 1,2 secondi il server usa le tabelle precedenti.

Modifica del Worker distribuita il 30 dicembre sulla versione attiva, mantenendo asset e collegamenti. Verificati il dominio principale del gioco e quello di riserva per tre enigmi italiani, compresa la precedenza dei voti di Mira e l'aggiunta di una stima mancante. Verificati separatamente disattivazione, indisponibilità e voto zero. Nessuna nuova build iOS. Non verificato su iPhone fisico. Il client può trattenere in memoria i dati già caricati fino al riavvio.

## Visore manuale solo nella Galleria amministrativa · 30/12/2026

Nel client Flutter rimossi il cubetto dello Shop, gli accessi dai singoli oggetti e i relativi suggerimenti di accessibilità, inclusi profilo, trofei, Osservatorio, Ruota, Avventura, Svela, prova di grado e traguardi. Il dettaglio interattivo è privato della Galleria e richiede un account amministratore con sessione attiva. Le sculture decorative, le animazioni dei premi e le anteprime di acquisto restano. Nessun interruttore remoto modificato. La descrizione del comando amministrativo nel ramo si riferisce al nuovo client. Il codice installato sui dispositivi cambia solo con una nuova versione dell’app.

Superati 97 test Flutter e un secondo gruppo mirato di 28 test in parte sovrapposti. Verificati la vetrina e l’anteprima di Sole d’oro a 320×568 e 430×932, saldo e inventario invariati dopo l’annullamento, navigazione riservata e scadenza della sessione. Analisi Dart senza errori o avvisi, 11 segnalazioni informative su import deprecati. Nessuna build iOS.

## Worker in produzione · 30/12/2026

Al momento di questo rilascio il Worker Cloudflare `affinity` serviva il 100% del traffico con la versione 640 `818cf069-13fe-411c-9d1b-db3523c69ae4`, distribuzione `3fa9d4aa-11ca-4ada-a8de-fe337e571fca`. La versione precedente era `61e54207-9e01-47df-953d-51b64799d28e`. Nessun cambio a main. Per il prossimo rilascio del server includere le modifiche di `af47734f` per non perdere le correzioni delle classifiche.

- La ricostruzione di `bcbb0998` ha lo stesso SHA-256 del JavaScript in produzione prima della modifica. Conteneva già le correzioni dell’economia. Applicata soltanto la differenza di `af47734f` rispetto a `284acc9e` per Worker ed eco. Conservate le modifiche di Mira e Party. Il JS distribuito, senza riferimento alla mappa sorgente, ha SHA-256 `e91998bc1d2d37b035690eaddd930b0469526f1c372b57b33d827997f57bc7c1`, verificato scaricandolo da Cloudflare.
- Verificati tutti i 20 collegamenti, risorse statiche, classi e configurazione di esecuzione. Identiche le risposte HTTP 200 prima e dopo per sito, Party, parole composte italiane, interruttori pubblici e versione minima, anche sul dominio di riserva per la versione minima.
- App Store Italia 1.26.3. Usato il codice di candidatura `94411707` con note di rilascio corrispondenti. Apple non espone lo SHA del binario. Superati 294 test Node sulla versione combinata. Compatibili le 2.352 soluzioni canoniche del catalogo della 1.26.3, 120 partite simulate in sei lingue sulle rotte di Lega ed economia e 240 reinvii. Nessuna partita scritta su account reali. Il client precedente continua a inviare l’abilità precedente e non descrive i nuovi bonus fino all’aggiornamento Flutter.

## Correzione delle classifiche · 30/12/2026

**Flutter e Worker su `codex/allusive-collezione-3d`**. Distribuire il Worker prima del client per le ricevute a fine partita. Nessun ricalcolo retroattivo. Per lo stato della distribuzione vedere la verifica del Worker qui sopra. Invariati formula Elo dei duelli, XP, monete e affinità.

- **Lega, settimana e mese.** Vittoria da 60 a 20 punti secondo gli indizi. Il bonus per i tentativi è di 8 al primo, 5 dal secondo al terzo, 2 dal quarto al decimo, poi zero. La difficoltà verificata dal server aggiunge da 0 a 12, il Daily risolto altri 20. Una sconfitta con almeno un tentativo e tre secondi di gioco vale 2. Le rese immediate valgono zero e non consumano il limite di 40. Le versioni precedenti senza conteggio dei tentativi possono documentare l'impegno con un secondo indizio.
- **Rete e app.** Coda ordinata per profilo, identificativo e data di fine conservati. Aggiornamento atomico dei punti e dell'abilità. Niente doppi accrediti al reinvio né trasferimenti a una settimana o un mese successivi. La fine partita mostra i punti confermati e la posizione nella Lega settimanale. Regole disponibili nelle sei lingue. La classifica aggiornata è disponibile alla lettura successiva.
- **Duelli e premi.** Aggiornamento della cache sui risultati classificati e controllo delle assenze oltre 45 secondi anche senza un primo contatto. Posizioni e premi escludono account di prova, bloccati o eliminati. Ripresa dei premi settimanali, stagionali e INFINITY verificata anche dopo interruzioni e richieste concorrenti.
- **Simulazioni locali.** Sei lingue, 20 partite al giorno per profilo per 42 giorni, 5.040 partite e 252 riscontri corretti. Su 1.200 duelli più 8 casi limite, le letture immediate obsolete scendono da 601 a zero. Abilità corretta in 40 chiusure Flutter su 40, prima zero. Daily separato con 1.200 risultati e altrettanti reinvii, nessuna discrepanza. Le 40 rese immediate passano da 80 punti a zero.
- **Controlli.** 273 test Node e 101 test Flutter superati. Ulteriore esecuzione mirata di 16 test Flutter, compreso il caso della posizione zero. Analisi Dart senza errori o avvisi, tre segnalazioni informative su import già deprecati. Dati di prova, nessuna build iOS.

## Verifica delle classifiche · 28/12/2026

**Solo collaudo locale su `284acc9e`**. Nessuna correzione applicata in questo giro. Gli esiti seguenti riguardano il codice del ramo e profili di prova. Restano da verificare sulla versione distribuita.

- **Classificata 1v1.** 24 profili e 1.200 duelli, di cui 840 soluzioni classificate, 120 rese, 120 abbandoni dopo un primo contatto e 120 Classiche. Saldi Elo e riepiloghi coerenti anche con 400 reinvii. Otto prove supplementari sulle soglie, sui limiti e su avversari di diversa abilità. Con la classifica già consultata, 601 letture immediate del vincitore su 1.200 hanno mostrato un valore precedente. Dopo la scadenza della cache tutti i 24 profili erano allineati. Nel caso isolato, classifica aggiornata a 15 secondi dalla lettura iniziale. Il primo giocatore abbinato che sparisce prima di comunicare la presenza può lasciare il duello aperto anche dopo 120 secondi.
- **Abilità enigmi.** Su 40 chiusure di partita Flutter, 30 soluzioni e 10 rese, `Gioco.fine` in `lib/servizi/dati.dart` invia a `lega-partita` il valore precedente a `registra`. Riprodotto con il Worker locale impostando solo la durata a 12 secondi. Tutte le 40 richieste accettate e tutti i 40 valori pubblicati indietro di una partita. Con due account nascosti il riepilogo personale in tutti e quattro i filtri globali può indicare 5° su 5 per il 3° su 3 visibili.
- **Lega, Settimana e Mese.** 5.040 partite in sei lingue, 20 per profilo al giorno per 42 giorni. I 252 riscontri giornalieri tornano. Nelle prove separate, il reinvio della stessa resa assegna altri 2 punti. Un esito vecchio può valere di nuovo nella settimana successiva. Le 40 rese immediate consumano il limite giornaliero e fruttano 80 punti. La schermata Rivela parla del punteggio della manche, senza esplicitare i 2 punti di Lega.
- **Daily.** 1.200 esiti in 30 giorni e 1.200 reinvii. Ordinamento e parità coerenti, 60 risultati troppo rapidi esclusi.

## Economia e risultati delle partite · 28/12/2026

**Ramo** `allusive-collezione-3d`, base `7be3c8d4`. App Flutter e logica del server in `eco/`. Nessuna modifica alle affinità, ai prezzi, alle soglie o alla formula dei premi. Nessun aggiornamento in produzione. Per applicare tutte le correzioni occorre distribuire anche il server.

**Confronto prima e dopo.** In 600 partite locali (450 vittorie, 150 rese, 180 prime soluzioni), i casi in cui la variazione mostrata differiva di un punto dalla differenza tra le due abilità visibili scendono da 158 a zero. Restano 9.123 XP e 4.351 monete finali partendo da 120. Due chiusure della stessa partita registrano una sola vittoria, un solo esito e una sola variazione. Le rivincite restano distinte. Altri 1.120 esiti verificano sette difficoltà, tentativi alle soglie, indizi, aiuti extra, stelle e punti della manche. Prova del riepilogo a 320 × 568 e 430 × 932 per vittoria con premio parziale, vittoria senza accredito e sconfitta.

**Portafoglio.** In 120 partite con dieci enigmi già risolti prima del passaggio online e 24 reinvii, togliendo i doppi premi si passa da 1.280 a 960 monete e da 4.000 a 3.000 XP. Il server conserva gli ID iniziali alla prima migrazione. Nessun ricalcolo retroattivo per i saldi già migrati. Il conteggio ai tetti usa gli importi entrati. Online una stima non aumenta il saldo. La soglia di livello si calcola sulla ricevuta, anche dopo un riavvio. Il video Daily esclude bonus livello e recuperi. Un rifiuto esplicito per saldo o prezzo blocca lo sblocco. Senza risposta rimane la spesa locale se salvata in coda, da reinviare con la stessa chiave. Non viene revocato automaticamente un bene già usato offline se il server rifiuta la spesa al rientro.

**Altre modalità.** Ricevute e importi parziali anche nei premi secondari, in Infinito, nei minigiochi, al podio Party e dopo i video del negozio. In Party lo storico include i moltiplicatori. La scadenza chiude il turno anche in caso di ritardo del timer. Nei tornei una vecchia conferma dopo il rimborso non iscrive di nuovo. Verificati anche 1 contro 1, Classificata, 2 contro 2 e Battaglia, inclusi reinvii, abbandoni e pareggi dove previsti.

**Simulazione a 180 giorni.** 51.840 partite distribuite tra tre profili (2, 20 o 50 al giorno) e quattro scenari di catalogo e recupero premi. Con 20 partite al giorno, 2.724 vittorie su 3.600 e un acquisto di gettoni a settimana, il profilo arriva a 17.826 monete e livello 51 con 392 enigmi fissi. Con enigmi sempre nuovi e premi recuperabili arriva a 71.802 e al livello 99 il giorno 50. Nel caso estremo di 50 partite al giorno sempre nuove rimangono 103.380 monete accantonate perché il recupero richiede ripassi. Sono ipotesi di collaudo, non dati dei giocatori. Verificare il consumo effettivo delle monete prima di ribilanciare.

**Controlli.** 271 test Node superati in una copia locale con il medesimo albero di dati delle affinità. Superati 268 test Flutter nella verifica estesa e due sessioni di 112 e 80 test mirati, in parte sovrapposti, dopo le correzioni al negozio. Analisi Dart senza errori o avvisi, 20 segnalazioni informative di deprecazione. Dati di prova, acquisti e rete simulati, risorse Flutter locali. Nessuna build iOS.

## Stabilità e consumi prima della consegna · 28/12/2026

Interventi in `apps/gioco` sul ramo `allusive-collezione-3d`, a partire da `6dc57cad`. Nessun cambio al motore delle affinità, ai modelli 3D o ai materiali App Store.

- **Grafica.** L’orologio comune salta i battiti che tutti i cicli avrebbero scartato. Con la base a 20 Hz e soli effetti a 10 e 5 Hz programma 10 risvegli al secondo. Un effetto senza limite riporta il timer alla frequenza piena. Le liste degli ascoltatori si copiano solo quando cambiano. Video del Profilo, stemmi, particelle e visore 3D tengono conto di visibilità, accessibilità e stato dell’app. Anche una chiusura durante l’avvio del video rilascia il lettore. Nello Shop le azioni dell’anteprima sfondo restano raggiungibili con testo al 150% a 320 × 568, 430 × 932 e 844 × 390.
- **Rete.** Sospesi i cicli di aggiornamento di Home e tornei in background. Le letture di stato di duelli, stanze e tornei non si sovrappongono. Si scarta una risposta superata dalla pausa e si recupera lo stato al rientro. In caso di errori ripetuti i tornei rallentano le richieste. Una mossa in coda non segue il giocatore su un altro account. Una disconnessione temporanea conserva la ripresa della stanza. Un round già risolto resta sul tabellone in 2 contro 2 e Battaglia.
- **Partita e premi.** Gestiti l’ingresso a tempo già scaduto, il ritorno dai risultati con una conferma aperta, gli indizi arrivati tardi e i doppi tocchi sul forziere. Conservati record con premio a zero e premi di Ordina e Svela anche con Indietro a serie conclusa. I timer locali di Party e LOKI si riallineano al rientro. La miccia nascosta usa una sola scadenza senza vibrazioni che svelino gli ultimi secondi. Il riepilogo settimanale usa i giorni del calendario locale e ignora tempi o indizi mancanti nelle medie e nei record.

**Collaudo locale.** Nove nuovi file di regressione Flutter. Eseguiti in gruppi i 356 file di test dell’app, 355 superati dopo i ricontrolli. Il gruppo di 122 file ha dato 487 successi e un errore sul cambio sessione con il codice in aggiornamento. Il caso è passato nelle successive esecuzioni isolate, anche insieme alle prove di avvio. Il gruppo da 205 ha dato 622 successi e un errore per l’assenza di `grafica_build` nella copia parziale del repository. Ripristinata la disponibilità locale dello sfondo già tracciato, il test di avvio è passato. Restano i limiti di `foto_test.dart` descritti sotto. Superati anche 196 test Node su logica di gioco, premi, Party, interruttori e visore. Verificati i 66 checksum App Store. Analisi Dart sui file toccati senza errori o avvisi, con 19 segnalazioni informative di API deprecate. Dati di prova e risorse Flutter locali, nessuna partita su server di produzione.

**Prova prolungata.** In 120 partite Classica con tempo simulato, dopo ogni chiusura il test ha trovato zero callback di animazione in attesa. Ai minuti 30, 60 e 120 la cache delle immagini è rimasta a 19.071 KiB, con zero immagini attive e zero in attesa. La memoria residente del processo Flutter di test era rispettivamente di 506, 514 e 527 MiB. Questi valori includono il processo di collaudo su Linux. Non misurano il consumo energetico o la temperatura dell’iPhone.

**Catalogo locale.** `maratona_catalogo_test.dart` ha simulato 10.800 partite (sei lingue, tre profili per lingua, 30 giorni da 20 partite). Nessuna nuova discordanza nei controlli automatici di categorie e temi. In «Per te» con i 110 enigmi locali, l’ultimo inedito è arrivato al giorno 7 in ogni lingua. Una ripetizione consecutiva per profilo con un solo enigma ancora da risolvere. Nello scenario ipotetico con testi approvati locali, da 435 a 444 enigmi disponibili, nessuna ripetizione consecutiva e ultimo inedito al giorno 26, al 27 in italiano. La prova non legge il catalogo live. Restano le eccezioni note nel calcolo locale della percentuale per `arc-en-ciel` in francese e `arco-íris` e `guarda-chuva` in portoghese, di competenza di Mira.

**Confronto fotografico.** Mancano le immagini di riferimento di `test/foto_test.dart`. In una copia temporanea di `6dc57cad` è stato possibile ricostruire il primo fotogramma, identico nel confronto con la modifica. Entrambe le revisioni si fermano alla riga 130 del vecchio test, che cerca i tasti di «bicchiere» nella schermata di benvenuto. La sequenza attuale è verificata da `flusso_ospite_daily_test.dart` a 430 × 932. Parte da «Entra come ospite», risolve la guida, controlla lo sblocco dopo Solo e completa il Daily sia da Oggi sia da Modalità. Nessuna immagine di riferimento creata nel progetto, nessun test esistente modificato.

**Verifica su dispositivo ancora necessaria.** Su iPhone 14 Pro Max, ripetere una sessione con duello, forziere 3D e Profilo animato, passare al Centro di controllo e tornare al gioco. Confrontare lo stato termico, il carico della GPU e l’energia a parità di luminosità e rete con la revisione precedente. Nessuna build iOS né pubblicazione.

## App Store · Duello e forziere · 28/12/2026

[Consegna aggiornata](../apps/gioco/app_store/stellare/README.md) per il gioco a `e209411c`. La sesta schermata è il duello 1 contro 1 in corso con un avversario di prova. Restano identiche le altre nove per lingua. Dopo la soluzione in Classica il giocatore apre il forziere del giorno a 11,33 secondi. Il filmato prosegue con Avventura e Home. Esclusa la Galleria 3D. Il confronto Bacheca giocatore e amministratore resta solo nell’anteprima di revisione.

Le schermate provengono dai widget Flutter. Il filmato usa i fotogrammi del visore WebGL del gioco per la superficie del modello, perché la WebView non viene registrata dal test su Linux. Durante il collaudo il cambio di superficie lasciava vuoti i fotogrammi 346 e 392. Corretta la cattura e aggiunto il controllo dei fotogrammi da 342 a 430 al montaggio. Verificati 66 file, 600 fotogrammi e audio per video, 89 fotogrammi della sequenza premio per ciascuna delle sei lingue, apertura del video e salto al forziere in Chromium su schermi simulati. Nessun caricamento su App Store Connect. Rimane il confronto con la build iPhone.

## Galleria riservata e duello localizzato · 28/12/2026

Su richiesta del proprietario, solo un account amministratore con sessione attiva vede **Bacheca → Galleria 3D**, anche quando l’Osservatorio è disattivato. L’interruttore generale resta `funzioni.collezione_3d`. In quella revisione restava la rotazione dei singoli oggetti, rimossa il 30/12. Resta disponibile l’Osservatorio. I 160 GLB restano nella distribuzione. La limitazione riguarda l’interfaccia. Corretto anche il titolo del duello nelle sei lingue, che in precedenza rimaneva in italiano.

Superati 81 test Flutter su permessi, Osservatorio, Bacheca, dettagli, ricompense e duelli, oltre a 13 test Node del visore e degli interruttori. Test con account simulati, nessuna modifica in produzione o compilazione iOS.

## App Store · Sei lingue · 28/12/2026

[Materiali e istruzioni per Claude](../apps/gioco/app_store/stellare/README.md) per il gioco a `a1d3c052`. Dieci schermate iPhone e un video di 20 secondi per lingua, da Flutter Test su Linux con dati dimostrativi. Superate le sei catture fotografiche e le sei sequenze da 600 fotogrammi. Verificati dimensioni, decodifica, audio e 66 somme SHA-256. La cartella è separata dai materiali in uso. Prima del caricamento verificare corrispondenza con la build, disponibilità delle funzioni e selezione delle lingue.

## Otto interventi per l’aggiornamento · 28/12/2026

Ramo `allusive-collezione-3d`, base `1b2f85bd`. Integrazione in Flutter, plugin iOS locale e unione dei progressi in Eco. Affinità invariate.

1. In Classica anche la vittoria su un enigma già incontrato allunga la serie. La resa la interrompe. Il premio di serie è separato dalla prima soluzione, con una riscossione per soglia e giorno e un tetto di 100 monete. Il saldo online richiede conferma. La sincronizzazione preserva record e soglie già impegnate.
2. Condivisioni localizzate in sei lingue, con percorso Daily senza soluzione e marchio Allusive.
3. Nessuna richiesta di voto alla prima uscita senza tentativi. I comandi facoltativi accessibili rimangono nel ripasso del Daily anche dopo la rivelazione immediata.
4. Aggiornamento simulato da salvataggi precedenti con due riaperture, ospite e account, progressi, acquisti e preferenze.
5. Voce di Mira regolabile separatamente, inizializzata rispettando il silenzio scelto in precedenza. Durante il parlato la musica scende al 24% e risale gradualmente.
6. Esiti speciali per primo colpo, ultimo secondo, record, rimonte confermate in duello e 2 contro 2 e conclusione del mondo in Avventura.
7. La riga esistente richiama il prossimo record, la soglia utile o le stelle mancanti al forziere secondo i progressi effettivi.
8. Gestione delle interruzioni iOS e del secondo piano. Scollegando le cuffie la ripresa richiede un gesto esplicito.

**Collaudo locale.** Superati 224 test Flutter e 83 in una seconda esecuzione parzialmente sovrapposta, più 28 test Node. A 120 minuti simulati nessun ticker residuo. Analisi Dart senza errori o avvisi, 20 note di deprecazione. Controllate le variabili delle 19 nuove chiavi nelle cinque traduzioni. Eventi iOS simulati. Restano le prove su dispositivo di aggiornamento dalla versione distribuita, StoreKit, chiamate, cuffie, consumi e temperatura. Nessuna build iOS o pubblicazione.

## Ritmo individuale, Mira e continuità fra dispositivi · 28/12/2026

Ramo `allusive-collezione-3d`, base [8309915c](https://github.com/Cindrime/Affinity/commit/8309915c0de601448ace8cd1f66663d42859c8bd). Per l'integrazione servono sia l'app Flutter con le sue risorse sia il worker con i moduli Eco. Tre [interruttori](INTERRUTTORI.md) accesi per impostazione predefinita nel codice. Nessun intervento in produzione.

1. **Ritmo individuale**. In Classica libera e Categorie, `funzioni.ritmo_personale` usa le nuove partite individuali documentate nella stessa lingua. Dopo due prove faticose favorisce opzioni più accessibili e dopo tre vittorie agevoli alza la difficoltà cercata. Osserva le ultime 12 voci per la sequenza e fino a 60 per i temi. Conserva una possibilità per ogni candidato. Su 1.000 estrazioni da un insieme di prova bilanciato, in Classica le facili dopo le difficoltà passano da 341 a 698 e le difficili dopo lo slancio da 308 a 676. In Categorie rispettivamente da 254 a 625 e da 299 a 638. L'effetto dipende dal catalogo disponibile. Nei 100 enigmi base della Classica, 96 sono normali. Invariati Elo, affinità, Daily, multiplayer e scelte esplicite.
2. **Mira**. Con `funzioni.mira_personale` e i personaggi adattivi attivi, nella guida automatica il risultato individuale può richiamare una rivincita, una svolta o un progresso documentato. Tra due interventi lascia almeno due esiti liberi, evitando frasi già usate nelle otto partite recenti valide. Restano prioritari guida scelta e inviti specifici. Testo in sei lingue, cinque battute italiane registrate e incluse nell'app. Riproduzione al tocco con audio attivo, interrotta all'uscita o in secondo piano. Il controllo `python3 apps/gioco/tool/verifica_voce_mira.py` verifica anche il segnale nelle due metà di ogni file.
3. **Premi**. Con `funzioni.recupero_premi` la quota esclusa dal tetto giornaliero nelle prime 60 partite su prime soluzioni verificate si recupera nei giorni successivi vincendo su enigmi già risolti. Fino a 60 monete al giorno comprese nelle 600. Il riepilogo separa accantonamento e accredito. Nelle [51.840 partite simulate](ECONOMIA_180.md) il profilo da 50 partite giornaliere con catalogo fisso recupera 4.352 monete entro il giorno 81. Con soli enigmi nuovi il residuo non si riscuote. Nessun ricalcolo retroattivo.
4. **Continuità**. Il server unisce traguardi, soluzioni e stelle e protegge le serie alla stessa data, senza sommare portafogli o duplicare premi. Flutter separa le risposte per sessione e conserva i movimenti oltre i primi 200. Verificati 202 movimenti offline, salvataggi in ordine inverso, cambio profilo, regali e ricevute interrotte. La conferma di acquisto attende verifica e salvataggio, con controllo del conto Apple quando presente. Restano da provare riconsegna reale StoreKit e sincronizzazione fra due telefoni fisici. Le vecchie ricevute possono essere prive dell'identificativo di conto.
5. **Visore 3D**. Trasferimento binario sul web, blocchi da 48 KiB su mobile, sospensione e chiusura del caricamento e gestione degli scorrimenti rapidi. Sui 160 GLB verificati byte per byte la stringa Base64 temporanea più lunga sul percorso mobile passa da 1.226.944 a 65.536 caratteri. Questa misura riguarda la conversione, non equivale al risparmio di RAM dell'app. Vedi [prove del visore](../apps/gioco/tool/visore_3d/README.md).

**Verifiche locali.** Superati 208 test Flutter e una successiva esecuzione mirata di 30 test con casi sovrapposti, 173 test Node del servizio e 6 test JS del visore. A 120 minuti virtuali nessun callback di animazione residuo alla chiusura. Analisi Dart dei file modificati senza errori o avvisi, 13 note di deprecazione. Compilazione Flutter Web in copia temporanea, accesso ospite fino alla prima parola in Chromium a 320×568 e 430×932 e decodifica con segnale per tutte le cinque voci in entrambi i formati. Servizi esterni e service worker esclusi dal banco di prova. Temperatura e consumi reali richiedono un telefono. Nessuna build iOS.

## Longevità delle modalità esistenti · 28/12/2026

Ramo `allusive-collezione-3d`, base `cb005ce1`. I [risultati e i comandi riproducibili](LONGEVITA.md) distinguono le simulazioni dai dati di gioco reali.

1. **Party TV**. Con `funzioni.varieta_party` le nuove stanze conservano lo storico recente di temi, spunti, carte e ruoli fra rivincite. Ripetizioni nella stessa posizione in 1.552 coppie su 3.000 prima e zero nel campione con rotazione.
2. **Avventura**. Distribuzione delle tappe più accessibili lungo i nuovi percorsi, con conservazione di quelli salvati e del segnalibro. Il catalogo di Verdure contiene una sola tappa facile.
3. **Detective**. Ordine casuale alla prima apertura, stabile alla ripresa. Nei cinque episodi del Corvo il primo sospettato era sempre colpevole. Ora lo è in 249 aperture su 1.000. Distinte le prove dalle ipotesi sul movente.
4. **Minigiochi**. Rotazione per profilo e lingua in Intruso, Svela e Catena libera, controllo delle sequenze iniziali di Ordina e meno confronti ridondanti in Ponte. Motore delle affinità invariato.
5. **Economia**. Il riepilogo distingue stima, zero confermato e accredito effettivo. Allineati gli importi al listino e ordinati gli invii dei movimenti per sessione. Sei scenari da 180 giorni, senza variazioni di prezzi o tetti.
6. **Multiplayer**. Posti ufficiali e vittorie condivise in Battaglia. Un ritiro volontario prima del termine esclude dal premio. Obiettivo dell'ultimo round sul 2–0 nel 2 contro 2. Simulate 4.000 partite.
7. **Sessioni prolungate**. Prova di 120 partite tramite tastiera Flutter con verifiche dopo 30, 60 e 120 minuti virtuali. Nessun callback di animazione rimasto alla chiusura. La temperatura richiede una misura su dispositivo.

**Verifica locale.** Superati 231 test Flutter su 53 file e 166 test Node. Controllate 22 chiavi e variabili nelle sei lingue. Analisi Dart senza errori o avvisi, con 12 segnalazioni informative di deprecazione. Compilazione Flutter Web in copia temporanea, archivio diviso e ricontrollato, avvio e ingresso ospite fino alla prima parola in Chromium a 320×568 e 430×932. Servizio di cache del browser disabilitato dal banco di prova, endpoint remoti e autenticazione esterna esclusi. La prova non copre il rilascio, il riscaldamento reale o la produzione. Le modifiche a Party e all'arbitraggio richiedono anche l'aggiornamento del worker. Nessuna build iOS.

## Collezione 3D e ritmo delle partite in produzione · 28/12/2026

Unito in `main` il ramo `allusive-collezione-3d` con i suoi 160 modelli. I cinque interruttori nuovi (`funzioni.collezione_3d`, `funzioni.sculture_3d`, `funzioni.osservatorio_personale`, `funzioni.gesti_ritratto`, `funzioni.ritmo_party`) sono accesi e descritti in `docs/INTERRUTTORI.md`. Da misurare su iPhone fisico temperatura, consumi e risposta dei tocchi sopra il visore.

## Sette interventi sulle modalità esistenti · 28/12/2026

Ramo `allusive-collezione-3d`, a partire da `252ad419`. Interventi nell’app Flutter, nel servizio delle partite e nella Party TV. Restano invariati catalogo, motore delle affinità, punteggi e accrediti ufficiali.

1. **Classica e duelli**. Durante la digitazione una parola già giocata mostra la percentuale precedente. Dopo un sorpasso il commento lascia spazio al record superato. La freccia accanto alla correzione recupera il testo originale per modificarlo, senza annullare o ripetere il tentativo. Una sola bozza locale, valida dieci minuti, è vincolata ad account, lingua, enigma e contesto di partita.
2. **Avventura**. Prima di consumare un indizio che ridurrebbe le stelle, il pulsante indica la variazione. Dal forziere si possono rigiocare direttamente le tappe risolte migliorabili, ordinate per stelle recuperabili. Si conserva il risultato migliore.
3. **Detective**. Alla ripresa si ritrovano gli indizi conservati e le esclusioni, senza anticipazioni. È possibile rivedere l’ipotesi prima di confermare l’accusa. Il verdetto ricollega le scelte alle prove utili e alle false piste.
4. **Minigiochi**. Catena identifica il legame debole, Ordina segnala lo spostamento e Svela passa dall’immagine al premio 3D rispettando il movimento ridotto. In Intruso e Ponte si può leggere l’esito prima di avanzare. Il confronto con Mira in Ponte resta raggiungibile anche su schermo piccolo. Verificati fine partita, doppio tocco, accredito unico e seconda partita.
5. **2 contro 2 e Battaglia**. Stanza e partita condividono il tempo aggiornato dal server, sospeso in background. Conferme e risposte tardive sono legate al round. A tempo esaurito la perdita di rete non equivale a una resa. Provati anche Intesa e Bluff.
6. **Tornei a punteggio**. Nel dettaglio personale compaiono posizione provvisoria, distacco, massimo teorico quando calcolabile e premio stimato. Alla chiusura valgono i risultati ufficiali. Negli spareggi si distinguono punti, soluzioni, tempo e ordine d’iscrizione. Verificata anche la qualificazione con due primi a pari merito e un solo ticket.
7. **Party TV**. L’interruttore `funzioni.ritmo_party` regola le pause delle nuove stanze in base a testo, risposte e sorpassi. Restano prioritari i tempi espliciti del formato. In classifica si vedono le risalite e sul telefono il prossimo titolo, anche dopo prove saltate. In Indovina la TV dispone più di sei risultati su due colonne.

**Verifica locale.** Superati 174 test Flutter su 48 file e 149 test Node. Compilazione Flutter Web e avvio fino alla scelta di accesso verificati su Chromium a 320×568 e 430×932. Controllate le nuove stringhe nelle sei lingue. Analisi Dart senza errori o avvisi, con 16 segnalazioni informative di deprecazione. Simulata una Serata classica di sei round con quattro telefoni senza risposte. Le pause complessive passano da 192 a 112 secondi a parità di tempi di gioco e voto. Altre prove con scrittura, voti, sorpassi e durata manuale. Nel browser, 12 viste Party con 4 e 10 partecipanti, TV 1280×720 e telefono 320×568, anche con nomi lunghi. Risolti 104 pixel di eccedenza nei risultati TV a dieci.

**Limiti e integrazione.** Prove con dati locali e servizi simulati. La distribuzione web richiede la divisione dell’archivio incluso in due parti, controllate byte per byte. Il rilascio richiederà anche il Worker aggiornato e gli asset Party coordinati con l’app. Nessun rilascio, build iOS, test su iPhone fisico o modifica a produzione.

## Osservatorio, ritratti e vittorie · 28/12/2026

Lavoro nell'app Flutter sul ramo `allusive-collezione-3d` dopo `5b7d74dd`. Nessun cambiamento ai valori di affinità, all'assegnazione dei premi o agli account.

1. **Osservatorio**. Dalla Bacheca si espongono trofei ottenuti, orbi posseduti, grado, record di serie e figure delle costellazioni completate. La visita tramite profilo pubblico usa solo ritratto, grado e serie già visibili. Il primo controllo a 320 punti e testo al 130% ha evidenziato un trabocco nella Bacheca. Corretto lo spazio dei due accessi e verificato nelle sei lingue.
2. **Traguardi e premi**. I dieci emblemi della serie sono consultabili dall'Archivio Daily al raggiungimento della relativa soglia, compresi i precedenti. Recluta e i gradi conseguiti sono nel Profilo. Scudo, moneta e gettone prendono il posto del forziere dopo l'apertura. In torneo si evidenzia l'ultimo biglietto confermato. Tutti i 160 modelli hanno ora un contesto di gioco. Il possesso, le condizioni della partita, le impostazioni grafiche e gli interruttori determinano cosa appare.
3. **Movimenti**. Il visore distingue le famiglie di oggetti e usa una base illuminata nella sala. Il regalo si muoveva in blocco. Separati coperchio e fiocco in Blender e controllati 25 campioni del movimento senza interferenze. Conservate le texture. Sorgente animato e GLB nel ramo.
4. **Ritratti**. Cinque gesti per i 22 busti. Nel duello le corsie mostrano miniature per lasciare la scena all'orbe. I modelli non hanno uno scheletro facciale. La revisione indipendente ha rilevato che il saluto restava possibile con i gesti spenti e che il tocco poteva restare attivo dopo una pressione di memoria. Corretti entrambi i casi e verificata la riattivazione al caricamento. Nuovi controlli `funzioni.osservatorio_personale` e `funzioni.gesti_ritratto`.
5. **Esiti**. Effetti specifici per primo indizio, rimonta verificata in duello e in coppia, Battaglia, promozione, Infinity e torneo. Esclusi i sorpassi dedotti da risultati incompleti. Dopo l'ultimo enigma della prova la promozione torna visibile anche se la lista era scorsa.
6. **Musica**. Una traccia originale di percussioni locale segue gli ultimi dieci secondi della partita a tempo. Si coordina con lettura dell'indizio, musica disattivata, cambio di scena e ritorno dallo sfondo. Un solo recupero per un caricamento tardivo.
7. **Consumi**. Una sola scena decorativa, qualità adattiva e disegno fermo a riposo. Con memoria insufficiente si libera anche il dettaglio interattivo. Su iOS la riserva interviene al 15% a telefono scollegato e si disattiva in carica o al 20%. Restano valide le protezioni termiche e la scelta Eco.

**Controlli e limiti**. Compilati il gioco Flutter Web e l'anteprima separata con 22 scene e dati simulati. Confronto byte per byte di 160 GLB (119,29 MB), 160 miniature (3,28 MB), visore e traccia audio. Caricati tutti i modelli in Chromium e riprovato il regalo dopo la separazione del coperchio. Controllati i formati 320 × 568 e 430 × 932, pausa dei disegni a riposo, passaggi Eco, tocco del profilo, cambio oggetto, podi e musica. Verifiche Flutter su 169 casi distinti, compreso il recupero della prova inglese dopo aver reso disponibili i dati locali di `data/motore`. Superati i controlli JavaScript dei movimenti e degli interruttori. Restano segnalazioni informative di deprecazione dell'SDK. Il caricamento dei modelli è distinto da una prova di ogni sblocco su account reale. Le stanze di esempio non sono partite in rete. Nessuna build iOS o pubblicazione in produzione. Restano da misurare su hardware la temperatura, i consumi e la composizione delle viste native.

## Modelli 3D nelle schermate · 28/12/2026

- **Integrati sul ramo `allusive-collezione-3d` dopo `4a1307f8`**. La Home e la partita usano un guscio trasparente per la sfera base e il modello della skin selezionata per i 12 orbi. Reazioni brevi ai cambi di modalità e ai tentativi. I comandi e i numeri restano in Flutter. Le comete della sala seguono l'orologio comune con un limite di 12 fotogrammi al secondo.
- **Oggetti in scena**. Profili personali e pubblici, vetrina del negozio, teca dei trofei vinti, ruota, premi, passaggi di grado, Lega, tornei e podio Party. In Avventura e nel forziere del giorno si apre il coperchio del modello 0261, separato in Blender. In Svela la ricostruzione appare soltanto dopo la soluzione. Le immagini personalizzate e i soggetti senza modello conservano il disegno. Restano invariati premi, affinità e acquisti.
- **Consumi**. Una scena decorativa attiva alla volta e nessuna rotazione continua. Le griglie e i modelli sotto 28 punti usano le miniature generate dai GLB. I 160 modelli aggiornati pesano 119,11 MB e le miniature 3,28 MB prima della compressione del pacchetto. Il selettore `funzioni.sculture_3d` consente di mantenere la sola galleria. Eco e protezione termica fermano il 3D anche nel dettaglio. Il sensore termico esistente è disponibile su iOS.
- **Verifiche**. Compilazione Flutter Web del gioco e anteprima separata con gli stessi widget e dati di prova. 123 test Flutter superati e 26 in una seconda sessione con sovrapposizioni. Verificati gli interruttori e l'identità di 160 GLB, 160 miniature e visore fra sorgenti, build reale e anteprima. In Chromium verificati il passaggio a Eco, il ritorno al 3D e la pausa del rendering dell'orbe mentre si scrive. Il profilo di prova, i comandi di navigazione e la simulazione termica non sono distribuiti nell'app. Nessuna build iOS né pubblicazione in produzione. Temperature, consumi reali e composizione delle WebView su hardware fisico restano da misurare.

## Collezione 3D · 27/12/2026

- **Modelli**. 160 sculture rifinite in Blender. Rigenerati da riferimenti isolati i cinque busti 0041, 0044, 0045, 0051 e 0053 e i trofei 0628, 0635, 0646 e 0675. Conservati gli ID e le illustrazioni di gioco. Il retro è una ricostruzione artistica. I GLB pesano insieme 118,92 MB prima del confezionamento e contengono 1.966.590 triangoli complessivi.

- **Integrata sul ramo `allusive-collezione-3d`** a partire da `e7b2d4a0`. Dal 28/12 il catalogo in Bacheca è riservato agli amministratori, con 160 illustrazioni e relative sculture statiche. Collegamenti contestuali in Profilo, Negozio, Avventura, Svela dopo la soluzione, Prova di grado e Ruota. La consultazione non assegna premi e non cambia lo stato degli acquisti. Interruttore `funzioni.collezione_3d`.
- **Visore**. Rotazione, zoom, confronto con il disegno e vista del rilievo. Si carica un modello alla volta, con ritorno all’illustrazione in caso di errore o protezione del dispositivo. Pagina locale generata da `apps/gioco/tool/visore_3d` con licenza Three.js incorporata. Testi nelle sei lingue.
- **Verifiche**. Reimportazione in Blender e confronto delle impronte dei 160 file. Nessun bordo aperto o non manifold rilevato. Compilazione web release del gioco, 59 test Flutter mirati e prova degli interruttori superati. Apertura di ogni modello nel visore Flutter Web tramite ingresso di prova senza account. Da controllare su dispositivi fisici il comportamento delle WebView, il consumo e la dimensione installata. Nessuna build iOS o pubblicazione in produzione.
## Party con Mira · ramo party-mira

Base `20a0bfe3`. Lavoro sul ramo, senza rilascio, build iOS o modifiche alle affinità.

- **TV e telefoni.** Mira in 3D sul tabellone, con posa leggera di riserva, 58 incisioni italiane di Melania per 29 situazioni, labiale animato, sottotitoli e dieci brani dell’album già presente. Regolazioni separate, conto alla rovescia e podio. Il nuovo interruttore `funzioni.party_palco` si applica alle nuove sale.
- **Motore.** 22 serate riviste e tre maratone adattive da 30, 60 e 90 minuti. 14 tipi di attività, più finali distinti, rotazione degli spunti, attese calibrate e indizi che avanzano anche quando nessuno risponde.
- **App Flutter.** Hub Party e accesso alla sala TV con codice, ritratto di Mira, partita locale su un telefono, riepilogo, condivisione e rivincita con rotazione dei giocatori. Il timer della Bomba tiene conto delle interruzioni. Il 3D e il parlato sono sul tabellone TV.
- **Prove.** Test del motore con 864 partite attive, 108 maratone senza risposte e verifiche separate per l’asta. Test Flutter mirati e schermate da widget. In Chromium, prova locale con dieci partecipanti simulati e controllo delle 131 scene delle tre riproduzioni a quattro giocatori. Il lettore supporta link diretti e Solo TV a schermo intero con tastiera. Istruzioni in [party/LEGGIMI.md](../party/LEGGIMI.md). Da provare su iPhone e TV fisici per prestazioni, audio e compatibilità.

## Enigmi: ogni lingua per conto suo, filtri meno severi, fatti e difficoltà (25/12/2026)

- **Lingue parziali**. Mira giudica ogni lingua da sola e l'enigma si salva con quelle riuscite: compare solo lì. Online (duelli, 2v2, battaglie, sfide, tornei) il server sceglie enigmi nelle lingue di chi gioca (`eco/lingue_enigma.js`). Daily, Serale e Weekend restano a 6 lingue. Senza italiano la scheda è nella prima lingua riuscita e non può andare nelle espansioni. Interruttore `enigmi-lingue`.
- **Filtri** (`strumenti/mira/enigmi_v3.py`). Nessun limite di parole o caratteri; numeri e date ammessi, anche nel semaforo e negli altri testi per scrivere enigmi. Se una regola boccia un indizio si riscrive solo quello.
- **Solutore**. Non scarta: indovina all'indizio 1-3 facile, 4 normale, 5 difficile, mai esperto con avviso in «Da approvare». Con più lingue vale quella di mezzo.
- **Fatti**. Seconda lettura di Mira: gli indizi falsi si riscrivono, quelli ancora dubbi arrivano con l'avviso. Interruttore `funzioni.fatti_mira`.
- **Scarti**. Eliminando un enigma si tocca «Troppo facile», «Sbagliato» o «Brutto»; Mira rilegge gli ultimi scarti prima di scriverne di nuovi. Interruttore `funzioni.motivi_mira`.
- **Difficoltà dai giocatori**. C'era già con minimo 10 partite: ora 30, parte dal solutore, vale anche per chi gioca in altre lingue. Con meno di 20 parole misurate contano direttamente quanti indovinano e con quanti indizi, poi il confronto col catalogo. Interruttore `difficolta-giocatori`.
- **Indizi lunghi**. Partita, duello su schermi piccoli e Party TV stringono il carattere o scorrono: niente tagli.

Prove: `test/test_enigmi_v3_lingue.py`, `test/enigmi_lingue_parziali.test.mjs`, `test/difficolta_pubblica.test.mjs`, `apps/gioco/test/indizi_lunghi_test.dart`. **Limite**: tutto provato con risposte simulate, mai con Mira vera (macchine spente): resa, qualità della seconda lettura e tempi per enigma sono da misurare alla prima accensione. La lettura dei fatti la fa lo stesso modello che scrive: riduce gli errori, non li esclude.

## Concetti per Mira · ramo allusive-spiegazioni

A partire da `f3927c84`, [15.000 concetti](../strumenti/enigmi_nuovi/CONCETTI.md) con 90.000 forme in sei lingue, significato italiano, 28 categorie, difficoltà stimata e 750 lotti da 20. L'esportatore offline W1 privilegia le 5.751 schede con copertura lessicale completa, di cui 2.619 per intero in tutte le lingue. Le 9.249 in riserva richiedono un'opzione esplicita. Per 3.589 la sola lacuna riguarda il tedesco.

Il generatore V3 utilizza il senso nelle nuove schede, controlla le soluzioni e isola le alternative fra tentativi. Verificati lettura integrale, esclusioni locali, vocabolari, bilanciamento, importazione simulata e cartelle di prova. Restano da validare la resa del modello e le traduzioni sul campo. Nessun avvio GPU, intervento sulle affinità, importazione in produzione o rilascio del gioco.

## Spiegazioni degli indizi · ramo allusive-spiegazioni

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

## Prove del primo mese · ramo allusive-spiegazioni

Dopo [996b3213](https://github.com/Cindrime/Affinity/commit/996b321338260edd1e1b024436f80232f66d9471) sono state corrette le categorie e i temi dopo il cambio di lingua, le forme dichiarate con trattini o cifre, la rotazione a catalogo esaurito e l’esclusione delle schede sospese in Avventura, nei minigiochi e nelle Costellazioni. Sul telefono compatto il campo e i comandi restano sopra la tastiera e il titolo di vittoria è leggibile. Corretto il supporto degli interruttori nel pannello pubblicità.

[Rapporto con risultati, metodo e limiti](QA_MARATONA_ALLUSIVE.md) · [827 ID](qa_spiegazioni/schede.tsv) · [540 giornate](qa_spiegazioni/giornate.tsv) · [128 viste e stati in due formati](qa_spiegazioni/viste.tsv).

Sul [commit 66b6aa43](https://github.com/Cindrime/Affinity/commit/66b6aa4303c14c7c9ee5b657c0fd614bc6463e60) sono passati 940 test Flutter, con il confronto fotografico eseguito a parte. Tutti i 319 file Node in `test` hanno avuto esito positivo tra prove iniziali e ripetizioni.

22.184 partite simulate locali, fra cui 18 profili da 20 partite al giorno per 30 giorni e 20 partite in stanze con quattro giocatori simulati. L’ultimo enigma nuovo compare il giorno 7 nella scelta automatica con soli contenuti inclusi e il giorno 26 o 27 nell’ipotesi con le schede approvate locali. Restano documentati dubbi su varianti, quattordici temi e una sottocategoria, tre casi linguistici senza percentuale locale e la mancanza del riferimento fotografico `foto/00_intro.png`. Nessuna operazione sul servizio in produzione, build iOS o modifica ai dati di Mira.

## Concetti per Mira · collegati alla produzione (25/12/2026)

[15.000 concetti](../strumenti/enigmi_nuovi/CONCETTI.md) in sei lingue con significato italiano, 750 lotti da 20, presi dal ramo `allusive-spiegazioni` (solo quel commit: le spiegazioni riviste e le prove del primo mese dello stesso ramo non sono in main). `strumenti/mira/concetti.py` sceglie i prossimi concetti liberi dal lotto 1 per `crea_ora_mira.py` e per la prova W1, senza doppioni con catalogo, enigmi del server e «Da approvare» nelle sei lingue. Il server ricorda i concetti già provati (`/api/enigmi-concetti`). Interruttore «Concetti pronti per Mira», acceso. Si usano solo le 2.619 schede con una parola intera nei sei vocabolari.

Corretti nello stesso lavoro: la coda «Da approvare» non veniva letta né per i doppioni né per il tetto. Controllo sul server vero del 25/12: 2.610 concetti liberi, 9 saltati perché varianti già accettate. Resta da misurare la resa del modello, alla prima macchina accesa.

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

Richiesta di Andrei (20/12): portare su TestFlight il prototipo `celestial-edition/` del ramo `allusive-celestial-edition`. Il prototipo resta sul suo ramo e non entra nel gioco; nell’app si rifanno le schermate in Flutter con i servizi veri.

| Ambito | Lavoro concluso | Verifiche e limiti |
| --- | --- | --- |
| Home | Sala dell’osservatorio (`assets/grafica/celeste/home.webp`), nucleo «Gioca» con comete, scelta dorata Classica/Classificata, «Oggi» con l’aurora, Storie e grado in alto. Su PC, tablet e telefono girato la sala è in largo (`home_larga.webp`: la stessa sala unita all’osservatorio del gioco), sfera a sinistra e comandi a destra; lì solo la prima schermata è larga, le altre restano in colonna. L’orbe del negozio va dentro la sfera di vetro. Durante la cerimonia della Classificata resta la Home con l’orbe. Interruttore `funzioni.celestial` (acceso). | `test/home_celeste_test.dart` a 430 × 932, 390 × 844 e 320 × 568, testo al 130%, italiano e tedesco. Le prove della Home con l’orbe spengono la sala in `test/flutter_test_config.dart`. |
| Musica | I 20 brani e i 4 stacchi dell’album Celestial (Suno, abbonamento di Andrei). I brani arrivano dal server (`eco/musica.js`, campo `scene`) e ogni modalità ha i suoi: Home, Solo, duello, battaglia e tornei, Party (telepatia, impostore, gran finale, premiazione), Detective, Avventura. Gli stacchi sono nell’app: firma all’avvio, vittoria e sconfitta nel duello, corona sul podio. Interruttore `funzioni.musica_server` (acceso). | `test/musica.test.mjs`, `test/musica_remota_test.dart` |
| Stile comune | Pannelli notte, pulsante d’oro, testate con il filetto dorato e i pulsanti tondi, riquadri delle destinazioni a tutta immagine. | Prove esistenti di Modalità, Competizioni e Daily. |
| Modalità | Daily, Storie, Minigiochi, La Cittadella, Altri modi di giocare, Archivio Daily. | Confronto con `web/studio/viste/modalita.jpg`. |
| Partita | Sfera fino a 200 punti al centro dello spazio libero, indizio in serif con «Indizio n di totale». | `test/schermo_test.dart` sui cinque formati. |
| Fine partita | Parola grande col cielo, frase di esito. | Prove di Classica, Daily e flusso offline. |
| Shop | Vetrina dell’orbe da sfogliare con Acquista o Usa. | Prova nel browser. |

**Seconda parte (22/12/2026)** · Tutte le altre schermate sono nella forma del prototipo e usano i dati veri.

| Ambito | Lavoro concluso |
| --- | --- |
| Pezzi comuni | `lib/widget/celeste.dart`: copertina illustrata, riga con medaglione, tessera, astrolabio, numeri, linguette, vetrina del libro, scena di Surrexi. |
| Oggi, Storie, Detective | Oggi è una pagina con tutto quello che cambia ogni giorno. Storie e Detective mettono la copertina del caso in vetrina. |
| Profilo, profilo pubblico, Club | Ritratto o stemma nell’astrolabio, numeri in riga, linguette dorate. |
| Party, Stanze, Tornei, Competizioni, Classifiche, Lega, Stagione | Copertine illustrate e righe comuni. La Battaglia e i duelli usano gli stessi servizi di prima. |
| Benvenuto e Surrexi | Surrexi con la sfera a tutta altezza (`assets/grafica/celeste/surrexi.webp`). Il logo con la «A» non cambia. |
| Minigiochi, Prova di grado, Infinito, Categorie, Allenamento, Costellazioni, Diario, Crea un enigma, Ruota, Amici, Posta, Impostazioni | Rifatte con gli stessi pezzi. |
| Laboratorio (admin) | «Sala di regia» con le quattro sezioni e i tre riquadri di sempre. |

Provate 76 schermate a 430 × 932 con un server locale pieno di dati, e le principali a 320 × 568 con testo al 130%, 375 × 667 e 1366 × 768. Le tracce «Studio Allusive» del prototipo non entrano finché non se ne conosce la provenienza. Saldi, avversari e classifiche finte del prototipo non sono stati portati.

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

## Giro completo delle modalità sulla nuova edizione (22/12/2026)

Partite vere su quattro telefoni simulati, con il server del gioco in memoria. Difetti corretti:

- **Duelli dal PC**. Rivincita e codice rispondevano «Completa il percorso» e le vittorie in Classica non contavano per la Classificata. [Prove](../test/duello_da_pc.test.mjs).
- **Stanza lasciata aperta**. Se l’app si chiude durante una stanza, Home e «Oggi» offrono «Rientra nella stanza» per un’ora. Chi esce con Indietro lascia il posto come prima.
- **Rivincita**. Il riepilogo del duello avvisa quando l’avversario l’ha già chiesta. Il codice non resta scritto nella lobby.
- **Virgolette**. Una citazione con altre virgolette all’interno usa quelle interne della lingua.
- **Tornei**. Dopo il codice si apre subito il torneo; chi è eliminato legge che è fuori e dove seguire le altre sfide.
- **Saldo**. La testata di ogni pagina ascolta le monete: guadagni e spese si vedono subito.
- **Inviti a duello**. Arrivano anche nella pagina Amici e appena si torna alla Home. Prima della Classificata un amico si sfida lo stesso: il duello è amichevole e il rating non cambia.
- **Orbe del negozio**. Resta la Home nuova: l’orbe scelto entra nella sfera di vetro.
- **Club**. Righe con l’azione a destra leggibili, date brevi, missioni, eventi e motti nella lingua del giocatore.
- **Ponte**. Surrexi mostra il ponte migliore tra vettori e parole del gioco.
- **Svela, Filo condiviso, riepilogo**. Messaggio al centro, «Tu: devi ancora giocare», niente «+0 punti esperienza».
- **Party TV**. Scelta della serata leggibile sul telefono, cifre moderne.
- **Filo condiviso**. L’esito della sfida parte appena il filo è finito, anche se poi si chiude il gioco sul risultato.
- **Benvenuto dal PC**. Lo spazio del tasto Google è riservato da subito: «Gioca subito» non si sposta più quando il tasto compare.
- **Catena**. Il legame vale nei due versi e conta anche la vicinanza di significato, come già nelle altre lingue: su 90 coppie naturali ne passano 9 su 10 (prima 1 su 4). Risposta immediata, senza aspettare la rete; il plurale della stessa parola non vale.

## Duelli 1v1 senza ripetizioni (24/12/2026)

- **Causa**. L’enigma lo proponeva il telefono di chi apriva la ricerca: il server non ricordava le partite passate e non guardava cosa aveva già giocato chi entrava per secondo.
- **Ora**. Il server tiene per ogni giocatore gli enigmi già usciti nei duelli, li unisce a quelli dei suoi progressi e ne sceglie uno nuovo per tutti e due (coda, codice, inviti, rivincita, rivali). Finiti i nuovi, tornano quelli di più tempo fa. Interruttore «Duelli senza ripetizioni». Solo server: vale per le app già installate. [Prove](../test/duelli_vari.test.mjs).

## App Store · schermate Celestial per iPhone

Su `allusive-app-store`, dalla revisione `84ebdffd`, il [pacchetto con galleria e istruzioni](../apps/gioco/app_store/celestial/README.md) contiene dieci scene per ciascuna delle sei lingue. Le catture usano i widget Flutter dell’app con tema iOS, cataloghi del gioco e dati dimostrativi. Coprono partita, vittoria, duello classificato, 2v2, Battaglia, Detective, Avventura, Party, accesso al Daily e costellazioni. Le sei esecuzioni di cattura sono passate. Controllate le serie visive e i 60 JPEG sRGB da 1320 × 2868. Dal 25/12/2026 sostituiscono la vecchia serie in `app_store/screenshots`. Il video resta quello precedente.

## Universo · 25 dicembre 2026

Ramo `allusive-universo`, base `6cda950f`. [Galleria delle 12 catture, percorsi da provare e simulazioni](universo/README.md). Integrazione in Flutter e nei servizi di prova. Nessun rilascio, build iOS, modifica remota agli interruttori o intervento sulle affinità.

- **Cielo personale.** 25 incisioni tematiche, figura di riserva, stelle esplorabili e tre storie tra coppie. Il diario conserva i ricordi, la tavola e il controllo del premio usano lo stesso insieme di enigmi attivi. Sfera progressiva nelle due Home, prologo illustrato dei dieci enigmi consultabile dalla Raccolta, traiettoria dei tentativi e cinque effetti d'esito. Conservate mappa di Solo e orbite di sblocco.
- **Storie e partita.** Tavolo Detective con collegamenti e note locali, due deduzioni specifiche per *La caduta del Corvo*. Paesaggi e alba dopo il boss in Avventura. Musica adattiva con le basi esistenti.
- **Insieme.** Sorpassi, replay numerico a duello confermato, svolta e contributi in 2 contro 2, fino a tre ricordi prima del podio Party, osservatorio Club a cinque stadi. I dati condivisi e il tabellone TV richiedono i servizi aggiornati del ramo.
- **Verifiche.** 112 test Node superati. Il giro generale Flutter ha dato 966 successi e 10 errori mentre i lavori erano in corso. I dieci casi (mappa Solo, traduzioni e risorse temporaneamente indisponibili durante due esecuzioni concorrenti) sono passati nella ripetizione isolata da 91 prove, seguita da 26 verifiche mirate superate. I conteggi si sovrappongono. Provati 320×568, 430×932, riduzione movimento, sei lingue e 10.800 partite simulate. Chromium locale per finale TV e telefono. Analisi Dart senza errori, nove avvisi in vecchi componenti Home. Escluso il confronto di `foto_test.dart` perché la cartella delle immagini campione non è nel repository. Restano da verificare su hardware audio, temperature, sincronizzazione e resa fisica.

## La guida si chiama Mira · 26 dicembre 2026

Richiesta di Andrei: «Surrexi» diventa «Mira» ovunque si vede.

- **Cambiati.** Testi dell'app nelle sei lingue, gioco web, messaggi e notifiche del server, Party, pannello admin, privacy, termini, crediti e bozze dei prodotti App Store. Il pannello «Chi scrive per Allusive» non offre più la vecchia intelligenza, tolta il 15/12.
- **Testi già salvati.** Pagine del diario, titoli delle espansioni e messaggi restano nel database com'erano; il nome si aggiorna mentre si mostrano ([server](../eco/nome_guida.js), `testoDellaGuida` nell'app). I nickname non si toccano.
- **Restano.** Indirizzi, chiavi salvate, id degli interruttori e dei prodotti, nomi di file e classi. Le voci storiche di questo registro conservano il nome di allora.
- **Immagini.** Lettura automatica delle immagini del gioco: nessuna scritta con il vecchio nome. I video non sono stati letti.
- **Prove.** [Nome della guida](../test/nome_guida.test.mjs), che fallisce se il vecchio nome torna nei testi.

## Stessa parola, indizi diversi · 28 dicembre 2026

Richiesta di Andrei: «I doppioni se hanno indizi diversi vanno bene».

- **Regola.** Due enigmi con la stessa parola sono doppioni solo se, in una lingua comune, almeno tre indizi sono uguali o quasi. Vale per «Importa file JSON» e per l'import automatico ([server](../eco/varianti_enigma.js)), per gli enigmi dei duelli e per il catalogo dell'app ([app](../packages/motore_gioco/lib/src/varianti.dart)). La produzione continua resta a un enigma per parola.
- **Enigmi nuovi.** 30 enigmi in sei lingue, riletti e corretti, in [un file di import](../strumenti/mira_import/enigmi/2026-12-28_trenta.json). Entrano in «Da approvare», nessuno è approvato da solo. Altri 57 in [un secondo file](../strumenti/mira_import/enigmi/2026-12-28_cartella.json): 22 in due lingue, 3 con qualche lingua in meno, il resto in sei. Poi 1.552 enigmi in otto file (`2026-12-29_gruppo_1` … `_8`): testi originali, corretti solo refusi, concordanze e parole rimaste in un'altra lingua. Un secondo controllo ha aggiunto singolari, plurali e grafie americane alle risposte accettate di 1.334 di questi enigmi e corretto otto frasi e otto categorie ([correzioni](../strumenti/mira_import/correzioni/2026-12-29_campione.json), [regola](../eco/correzioni_enigmi.js)). Poi li abbiamo letti tutti, in tutte le lingue: corretti 1.254 testi in 762 enigmi, 17 categorie e le risposte accettate di 530 versioni ([elenco](../strumenti/mira_import/correzioni/2026-12-29_lettura_completa.json)). Infine una prova alla cieca, con chi vedeva solo gli indizi: corretti 387 indizi in 165 enigmi e aggiunte risposte giuste in 473 versioni ([elenco](../strumenti/mira_import/correzioni/2026-12-29_prova_cieca.json)).
- **Prove.** [Import](../test/importa_json_admin.test.mjs) e [motore](../packages/motore_gioco/test/motore_test.dart).

## Parole composte · 29 dicembre 2026

Richiesta di Andrei: «permettere gli spazi, in un futuro si potrebbero integrare molte più parole composte».

- **Regola.** Una parola composta vale con lo spazio, attaccata, col trattino, senza accenti e con un refuso sicuro, sia come soluzione sia come tentativo, nelle sei lingue. «porta foglio» vale «portafoglio». Due parole qualsiasi restano sconosciute e vanno in «Parole sconosciute».
- **Particelle.** Articoli, «to», «zu» e riflessivi davanti alla parola non contano («to whisper» vale «whisper», «l'albero» vale «albero», «se laver» vale «laver»). In inglese, italiano e tedesco un verbo con la sua particella («give up», «andare via») vale come il verbo. [Elenco](../eco/particelle.js), uguale nell'app.
- **Nomi.** Una soluzione di più parole, come nome e cognome, si riconosce anche se non sta nell'elenco, con refusi e lettere straniere («Ibrahimović»).
- **Voto.** Quello del composto nelle tabelle dell'enigma, sennò il più alto fra le sue parole. Se una delle sue parole è la soluzione vale 80, mai 100. Stessa regola nel [server](../eco/composti.js) e nell'[app](../packages/motore_gioco/lib/src/sasd.dart).
- **Elenco.** Circa 74.000 voci in [data/composti](../data/composti), da catalogo, schede dei concetti, Wikidata (CC0) e un elenco scritto a mano. Per aggiungerne si mette una riga in [strumenti/composti](../strumenti/composti) e si lancia `node strumenti/composti/prepara.mjs`: l'app scarica l'elenco nuovo dal server, senza build.
- **Modalità.** Partita, Daily, tornei, stanze, duelli, Party, Catena, Ponte, Al contrario, Testimone, club e dettatura. Le soluzioni composte ora escono anche in Avventura, stanze e Party. Restano di una parola sola le tessere dei minigiochi e il bersaglio di Al contrario.
- **Interruttore.** «Parole composte» (`funzioni.parole_composte`), acceso.
- **Prove.** [Server](../test/composti.test.mjs), [motore in sei lingue](../packages/motore_gioco/test/composti_test.dart), [partita dalla tastiera](../apps/gioco/test/composti_app_test.dart), ogni soluzione in ogni scrittura su [server](../test/particelle.test.mjs) e [motore](../packages/motore_gioco/test/particelle_test.dart).

## Tutte le parole · 29 dicembre 2026

Richiesta di Andrei: «Voglio tutte le parole del mondo nel server. Nessuna esclusa».

- **Regola.** Una parola che il telefono non ha si cerca nel [server](../eco/tutte_parole.js) (`GET /api/parola/<lingua>/<parola>`). Se esiste vale come la parola del gioco che le somiglia di più: 80 se quella è la soluzione, mai 100, e 0 se non somiglia a niente. Un voto suo nelle tabelle dell'enigma vince. Un probabile errore di battitura resta una correzione.
- **Dati.** [data/parole](../data/parole), 128 pezzi per lingua. Li calcola [strumenti/parole](../strumenti/parole) su GitHub Actions («Tutte le parole»): testi FineWeb (ODC-BY), nomi da Wikidata (CC0). Per rifarli si cambia `strumenti/parole/avvia`. Non serve una build.
- **Senza rete.** L'app aspetta al massimo un secondo e mezzo, poi vale ciò che sa il telefono.
- **Interruttore.** «Tutte le parole» (`funzioni.tutte_le_parole`), acceso.
- **Prove.** [Server](../test/tutte_parole.test.mjs), [motore](../packages/motore_gioco/test/tutte_le_parole_test.dart), [partita dalla tastiera](../apps/gioco/test/tutte_le_parole_app_test.dart), [server vero](../strumenti/verifica_server/parole_vivo.mjs).
