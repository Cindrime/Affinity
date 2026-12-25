# Allusive · Il primo mese a 20 partite al giorno

Ramo `codex/allusive-spiegazioni`, base `475cba89`. Le correzioni e le prove di partita sono nel [commit 66b6aa43](https://github.com/Cindrime/Affinity/commit/66b6aa4303c14c7c9ee5b657c0fd614bc6463e60). I dati sono locali. La revisione dei testi è nel [commit 996b3213](https://github.com/Cindrime/Affinity/commit/996b321338260edd1e1b024436f80232f66d9471).

**Il risultato più importante riguarda la varietà.** Nello scenario italiano con scelta automatica il giocatore incontra l’ultimo enigma nuovo il giorno 7 con il solo catalogo gratuito incluso. Caricando in memoria anche le 407 schede approvate presenti sul ramo, l’ultimo inedito compare il giorno 27. La disponibilità effettiva dipende dal server, dalle assegnazioni e dalla lingua. Questo confronto non misura l’uso reale degli utenti.

## Cosa succede in un mese

[18 profili](qa_spiegazioni/profili.tsv) · [540 giornate](qa_spiegazioni/giornate.tsv) · [Prove Flutter](../apps/gioco/test/maratona_catalogo_test.dart)

Ogni profilo parte da zero e gioca 600 volte dal 1° al 30 gennaio 2027 simulati. Si apre con il Daily locale, poi si giocano 19 partite di Classica. Il seme casuale 26025 rende confrontabili difficoltà, tentativi, richieste di indizi e rese. I 511 successi e le 89 rese per profilo sono prescritti dalla simulazione. Non stimano l’abilità umana.

| Percorso | ID diversi risolti | Partite su ID già risolti | Ultimo giorno con un ID nuovo |
| --- | ---: | ---: | ---: |
| Rotazione tra categorie, tutte le lingue | 108 | 468 | 19 |
| Scelta automatica, tutte le lingue | 110 | 470 | 7 |
| Scelta automatica con approvati, italiano | 444 | 79 | 27 |
| Con approvati, inglese | 439 | 87 | 26 |
| Con approvati, spagnolo | 435 | 90 | 26 |
| Con approvati, portoghese | 439 | 87 | 26 |
| Con approvati, francese | 436 | 90 | 26 |
| Con approvati, tedesco | 438 | 87 | 26 |

- **Categorie** alterna le dieci categorie gratuite disponibili, 57 partite ciascuna oltre ai 30 Daily. Una categoria esigua si esaurisce presto. La rotazione continua a richiedere quella stessa categoria.
- **PerTe** usa `Gioco.enigmaPerTe` senza filtri. Dopo aver esaurito le soluzioni ora privilegia gli ID esterni alla cronologia, poi la metà giocata meno di recente. Su sei profili le ripetizioni immediate scendono da quattro a una per profilo. Nelle sei lingue resta la stessa scheda («coniglio»), giorno 7, partita 14. Dopo una resa era l’unico ID irrisolto. Il test protegge la precedenza dell’ultimo enigma irrisolto e prova anche il caso limite con una sola scheda disponibile.
- **ConApprovati** usa la stessa selezione con `sostituisciAehtra` e i filtri di lingua, parole duplicate e assegnazioni dell’app. Non carica le schede riservate. È un’ipotesi sulla disponibilità. Le revisioni di testo non contengono tutti i metadati e le decisioni del server.
- Nei primi due percorsi i tentativi errati impiegano il motore e i dati linguistici locali. Nel terzo il punteggio delle ipotesi errate è controllato. In tutti i casi il gioco decide se accettare la soluzione. Si provano ripetizioni, fine partita, indizi, anteprima premi e registrazione, rileggendo i progressi dalle preferenze di prova dopo ogni giornata. Nessun doppio accredito di esperienza o monete sulle ripetizioni già risolte.

## Cosa è stato corretto

**Spiegazioni.** Sono state riesaminate 24.810 coppie, cinque per ciascuna delle 4.962 versioni linguistiche. Il confronto dei JSON ha isolato 10.647 riscritture su 823 degli 827 ID unici. Per Natale l’Avvento spiega l’attesa, il presepe raffigura la nascita a Betlemme e la data del 25 dicembre riguarda molte comunità cristiane nel mondo. [Conteggi per scheda](qa_spiegazioni/schede.tsv) e [conteggi per lingua](REGISTRO_ALLUSIVE.md#spiegazioni-degli-indizi--ramo-codexallusive-spiegazioni). Le modifiche amministrative successive hanno precedenza quando lo prevede il server. Il controllo editoriale non costituisce una verifica storica o scientifica indipendente di ogni affermazione.

**Cambio di lingua.** La ricerca nei dizionari di categorie e temi usava la parola tradotta come chiave italiana. Adesso rispetta prima i metadati espliciti della scheda, poi cerca la parola originale. Misura sulla base con 392 schede, incluse le due extra. Le due extra originariamente prive di assegnazione rimangono tali.

| Lingua | Differenze rispetto all’italiano prima, per ciascuna mappa | Dopo | ID risolti diversi con rotazione prima | Dopo |
| --- | ---: | ---: | ---: | ---: |
| Italiano | 0 | 0 | 108 | 108 |
| Inglese | 354 | 0 | 27 | 108 |
| Spagnolo | 327 | 0 | 30 | 108 |
| Portoghese | 343 | 0 | 31 | 108 |
| Francese | 368 | 0 | 26 | 108 |
| Tedesco | 370 | 0 | 26 | 108 |

**Soluzioni con segni.** La partita riconosce le forme dichiarate con trattino anche se digitate unite o con lo spazio disponibile sulla tastiera del gioco. Per l’acqua, «H2O» viene accettata e «ho» o «H3O» non risolvono l’enigma. La tastiera fisica ammette cifre e trattino. Su quella a schermo si può scrivere la parola per esteso. Il controllo riguarda le soluzioni esatte locali e conserva la precedenza di un verdetto fornito alla partita. Nessun cambiamento ai vettori, alle tarature o ai punteggi di Mira.

**Contenuti sospesi.** Due prove inizialmente fallite hanno riprodotto la selezione di contenuti esclusi. Quando si formano i mondi, si sceglie il boss o si prepara la lista delle parole per i minigiochi, si applicano gli ID sospesi o tolti. Le Costellazioni escludono le schede sospese dai conteggi. La prova verifica le tappe salvate, le stelle e il ripristino alla riattivazione. Non simula una revoca ricevuta durante un round già iniziato.

## Copertura delle partite

| Prova | Partite | Cosa misura |
| --- | ---: | --- |
| Due passaggi su 827 schede in sei lingue | 9.924 | Testi, indizi, varianti e conclusione della partita locale |
| 20 partite per 12 categorie in sei lingue | 1.440 | Appartenenza e rotazione senza ripetere un ID prima di esaurire il gruppo nel test |
| 18 profili per 30 giorni da 20 partite | 10.800 | Selezione effettiva dell’app, cronologia, salvataggi e premi |
| [Stanze simulate](../test/maratona_stanze.test.mjs) | 20 | Quattro profili, 80 round, cinque partite per 2 contro 2, Battaglia, Intesa e Bluff |
| **Totale del protocollo** | **22.184** | Escluse repliche diagnostiche e prove di singole risposte |

La prima prova comprende 392 schede incluse e 407 approvate con due ID condivisi, più 30 riservate. Le varianti linguistiche sono provate anche quando l’accesso normale è limitato. Si controllano a parte 12.813 inserimenti di soluzioni e grafie alternative. Nei primi due gruppi gli errori hanno un valore controllato per isolare la logica di gioco. I controlli non sbloccano contenuti sugli account.

Il secondo gruppo usa la base completa, con le disponibilità per lingua. In 20 partite ci sono 20 ID distinti per Geografia, Arte e cultura, Scienza, Natura, Cibo e cucina, Casa e oggetti, Trasporti e viaggi, Mente ed emozioni. Scendono a 18 per Tecnologia, 17 per Sport e giochi, 11 per Persone e mestieri e 2 per Storia. Storia e Mente ed emozioni mancano nel solo sottoinsieme gratuito iniziale.

Le stanze usano il Worker con archivi in memoria, orologio controllato e richieste esterne bloccate. I giocatori cambiano lingua e posizione. Si controllano accordo delle quattro viste sui punteggi, vincitori, ordine in Bluff, passaggi in Intesa e limite dei cinque premi in posta. Restano fuori latenza, rete reale, connettività tra televisore e telefoni e servizi di produzione.

## Schermate

[Inventario delle viste](qa_spiegazioni/viste.tsv) · [File e righe raggiunte](qa_spiegazioni/moduli.tsv)

128 stati distinti a 320×568 e 430×932, per 256 acquisizioni Flutter. Sono 22 stati base, 37 fra percorsi e minigiochi, 27 social e multiplayer, 42 amministrativi. Comprendono componenti, pannelli e stati vuoti. La dimensione maggiore corrisponde alle dimensioni logiche di iPhone 14 Pro Max senza simulare il dispositivo fisico. Il pannello delle spiegazioni di Natale è stato aperto in sei lingue su entrambi i formati. L’atlante generale è in italiano.

Sui telefoni bassi i comandi e la risposta risultavano coperti dalla tastiera. Ora il centro può scorrere mentre i controlli restano accessibili nella configurazione compatta provata. Il titolo di vittoria ora cede spazio alle parole accorciando prima le linee decorative. Corretto anche il supporto Material degli interruttori pubblicitari nell’amministrazione.

Le due raccolte LCOV misurano separatamente le righe raggiunte durante la suite generale e quelle delle prove mirate. Non vanno sommate. Insieme toccano i 74 file con righe eseguibili tra i 76 in `lib/schermate`. Gli altri due raccolgono dati per Party e traduzioni dei verbali, esercitati tramite le rispettive prove. Questa misura non garantisce tutti i percorsi di ogni finestra, dispositivo, lingua e servizio esterno.

## Anomalie da tenere separate

- [Soluzioni e indizi](qa_spiegazioni/soluzioni.md). Otto osservazioni principali su sette ID più lacune di flessione. Per esempio, la lista italiana di `aehtra-786` contiene «archeologhi» e omette «archeologi». Le liste delle risposte e gli indizi sono rimasti invariati per distinguere la revisione delle spiegazioni da una scelta sulle forme accettate.
- [Temi e mondi](qa_spiegazioni/temi.md) e [390 schede classificate](qa_spiegazioni/temi.tsv). Quattordici associazioni tematiche da rivalutare e «fungo» tra le piante. I tre mondi iniziali corrispondono ai titoli. Nessun riordino dei progressi salvati.
- **Per Mira.** Con i soli vettori locali, su `gen-480f5d67680a3d42bda4` in francese (*arc-en-ciel*) e portoghese (*arco-íris*), e su `gen-945edf02479e62f503aa` in portoghese (*guarda-chuva*), i diversivi provati non ricevono percentuale. Il tentativo non viene conteggiato e la risposta esatta risolve la partita. Il test registra questi casi e fallisce se ne compaiono di nuovi. Verificare la normalizzazione del trattino nella ricerca del vettore della soluzione. Non è una misura delle valutazioni private del server.

## Riproduzione

Dalla radice con i dati linguistici locali presenti, poi nella cartella Flutter con le dipendenze risolte. La variabile per le acquisizioni è facoltativa. Senza di essa i test non scrivono schermate.

```sh
node --import ./test/registra.mjs --test eco/testi_approvati.test.mjs test/spiegazioni_multilingue.test.mjs test/traduzioni_enigmi.test.mjs test/qa_catalogo_modalita_lingue.test.mjs test/maratona_stanze.test.mjs
cd apps/gioco
flutter test --no-pub --reporter=expanded test/maratona_catalogo_test.dart
flutter test --no-pub test/mondi_intruso_lingue_test.dart test/lingue_partita_test.dart test/spiegazioni_risultato_test.dart
ALLUSIVE_ATLANTE="$(mktemp -d)" flutter test --no-pub --concurrency=2 test/viste_*test.dart
```

I record `PROFILO` riportano per ogni giorno sia i primi incontri sia gli ID già risolti. La differenza rispetto a 20 indica le riprese di schede viste ma ancora irrisolte. I record `BIS` isolano le ripetizioni immediate. Per il catalogo esteso non si può dedurre il numero reale di schede attive da `testi_approvati.json`.

## Verifiche sul ramo

- Il confronto strutturale dei cinque JSON rispetto a `475cba89` conferma che cambiano esclusivamente le spiegazioni. Sono passate 63 prove Node mirate sui testi e sulle modalità linguistiche, più 21 prove del gruppo stanze compresa quella contenitore.
- Tutti i 319 file Node nella cartella principale `test` hanno avuto un esito positivo tra il primo giro e le ripetizioni, incluso il confronto dei dati locali di Mira. Tredici file hanno richiesto i dati del checkout parziale o la porta locale di prova. Dopo il recupero dei metadati mancanti, le 164 prove del sottoinsieme che include `versioni_ter` sono passate.
- Nel primo giro generale Flutter, sette errori hanno riguardato il titolo compatto in sei lingue e il requisito della Classificata per ospiti. La resa del titolo è stata corretta. Per l’ospite si controlla ora l’intero requisito di vittoria su dieci enigmi diversi in Classica 1v1, già indicato dall’app. Le prove mirate sui due casi sono passate.
- Esecuzione Flutter conclusiva su `66b6aa43` con 307 file e 940 test superati in 10 minuti e 11 secondi. Sono inclusi i 18 profili. I risultati coincidono con le prove separate. Per ripeterla, da `apps/gioco` eseguire `flutter test --no-pub --reporter=expanded --concurrency=3 $(find test -maxdepth 1 -name '*_test.dart' ! -name 'foto_test.dart' | sort)`.
- Il confronto fotografico separato `flutter test --no-pub test/foto_test.dart` si arresta per assenza di `test/foto/00_intro.png`. Non è stata creata una base di confronto dalle nuove schermate. Le acquisizioni dell’atlante servono all’ispezione, senza sostituire la prova mancante.
- Analisi Dart sui file della modifica senza errori o avvisi, con 19 segnalazioni informative di API deprecate. Si è utilizzata l’app Flutter locale con dati di prova. Nessuna build iOS, modifica a main o pubblicazione del gioco.
