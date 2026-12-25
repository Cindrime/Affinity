# Temi, categorie e mondi di Allusive

## Ambito della verifica

Revisione locale delle 390 schede di base. Il file [temi.tsv](temi.tsv) riporta per ciascun ID la parola italiana, le assegnazioni, la difficoltà iniziale e l’accesso alle modalità. Si è considerato un profilo nuovo con il solo catalogo incluso, senza cronologia, aggiunte del server, difficoltà aggiornate o sospensioni. I conteggi derivano dai dati e dalla lettura dei filtri Dart.

Le 390 parole e i 390 ID sono distinti. Le chiavi di `temi.json` e `categorie.json` coincidono esattamente con le soluzioni. Ogni coppia categoria e sottocategoria esiste nella tassonomia. La copia pubblica delle categorie in `contenuti` coincide con quella dell’app.

## Assegnazioni esaminate

Il tema raggruppa parole per associazione. La categoria identifica il significato scelto negli indizi. I due raggruppamenti possono differire. Il registro `casi_difficili` motiva 29 scelte di categoria. Per esempio, «Mosca» è la capitale russa, «ancora» è un attrezzo nautico e «arbitro» rientra negli sport di squadra per scelta editoriale.

Le note seguenti indicano i casi individuati leggendo il senso delle schede. Le osservazioni sul tema riguardano la coerenza editoriale. In particolare, un barometro o un microscopio possono essere oggetti d’uso abituale in contesti professionali.

**Esito del 25/12/2026.** Spostati di tema: batteria e tastiera (Tecnologia di casa), gomma (Oggetti di tutti i giorni), pacifico (Fiumi e acque), pinguino (Montagna e neve), microscopio (Idee della scienza e del pensiero), barometro (Cielo, luce e orientamento), sonno (Emozioni e sentimenti), girasole e orchidea (Savana e foreste, con le altre piante). Nessuna di queste schede è tra quelle iniziali, quindi i tre mondi di partenza non cambiano. Cactus, deserto, duna e sahara restano in Savana e foreste, l’unico tema di ambienti naturali caldi. Fungo resta in Piante e fiori, perché la tassonomia non ha una voce per i funghi. La tabella e `temi.tsv` descrivono la situazione precedente.

| Parola | Tema o sottocategoria esaminati | Esito | Evidenza |
|---|---|---|---|
| barometro | Oggetti di tutti i giorni | Da rivedere · tema | La scheda riguarda uno strumento di stazione meteorologica. |
| batteria | Musica e strumenti | Da rivedere · tema | Capacità, terminali e alimentazione identificano la batteria elettrica. |
| cactus | Savana e foreste | Da rivedere · tema | La definizione richiama esplicitamente l’ambiente desertico. |
| deserto | Savana e foreste | Da rivedere · tema | La scheda descrive l’aridità e la scarsità di vegetazione. |
| duna | Savana e foreste | Da rivedere · tema | Gli indizi descrivono i depositi sabbiosi del vento anche sulle coste. |
| fungo | Piante e fiori | Da rivedere · sottocategoria | Il primo indizio esclude il regno vegetale e il quinto identifica i miceti. |
| girasole | Piccole creature | Da rivedere · tema | Gli indizi descrivono una pianta dal grande disco, con semi da olio. |
| gomma | Bagno e pulizia | Da rivedere · tema | L’oggetto cancella la grafite dalla carta e si tiene insieme alle matite. |
| microscopio | Oggetti di tutti i giorni | Da rivedere · tema | Gli indizi richiamano l’uso in laboratorio e l’osservazione cellulare. |
| orchidea | Piccole creature | Da rivedere · tema | Gli indizi descrivono il fiore e la pianta, senza riferimenti alla piccola fauna. |
| pacifico | Paesi e terre del mondo | Da rivedere · tema | I cinque indizi riguardano un oceano. |
| pinguino | Animali di casa e del bosco | Da rivedere · tema | Gli indizi richiamano l’habitat marino e le ali adattate al nuoto. |
| sahara | Savana e foreste | Da rivedere · tema | La soluzione è il più grande deserto caldo. |
| sonno | Animali di casa e del bosco | Da rivedere · tema | La scheda descrive il riposo e le sue fasi senza un riferimento agli animali. La categoria Corpo umano descrive la funzione fisiologica. |
| tastiera | Mobili e stanze | Da rivedere · tema | Gli indizi descrivono una periferica di scrittura, anche virtuale. |

## Filtri al primo avvio

- **Categorie** ammette 108 schede di base, ripartite tra 10 categorie e 33 sottocategorie. La schermata ricontrolla la corrispondenza prima di avviare ogni partita. Storia e Mente ed emozioni non hanno schede libere. La tassonomia di Storia riserva quattro voci vuote agli enigmi futuri, come indicato nelle regole editoriali.
- **Allenamento** rende selezionabili 16 temi con almeno tre schede libere. La colonna del TSV indica l’idoneità iniziale. La scelta effettiva privilegia le parole valutabili offline e tiene conto di cronologia e difficoltà.
- **Avventura** usa la chiave italiana anche per le traduzioni composte, richiede almeno dieci schede per tema e presenta fino a otto mondi. Il profilo iniziale ne ha 3. I titoli corrispondono agli insiemi mostrati. Gli ingredienti e gli utensili spiegano le associazioni con la colazione e la cucina. Un percorso già salvato o una diversa difficoltà ricevuta dal server può cambiare l’ordine delle tappe.
- **Costellazioni** usa l’intero catalogo disponibile nella lingua scelta. I due extra di Classica, «matita» e «pavone», sono fuori dalle 390 schede. Non hanno un’assegnazione inclusa nei due dizionari. Finiscono in «Varie» e restano fuori dai filtri tematici e di categoria.
- **Intruso** richiede parole singole nella lingua attiva, note al motore, e almeno due temi con quattro parole ciascuno. L’idoneità in Avventura vale anche per alcune traduzioni composte che Intruso esclude.

| Mondo | Titolo | Schede idonee | Prime dieci tappe | Boss |
|---|---|---|---|---|
| 1 | Colazione e cose dolci | 18 | bicchiere, pane, biscotto, cioccolato, formaggio, farina, uva, limone, miele, lampone | latte |
| 2 | Verdure e cucina | 12 | forchetta, pentola, lasagna, cipolla, padella, lattuga, riso, frittata, spaghetti, patata | carota |
| 3 | Oggetti di tutti i giorni | 11 | imbuto, orologio, ombrello, chiave, valigia, pinza, martello, portafoglio, zaino, cacciavite | cuscino |

### Sospensioni amministrative

Con il filtro iniziale una scheda sospesa poteva ricomparire nelle tappe di Avventura o nel gruppo di Intruso. Il problema è stato riprodotto con ID sospesi nei dati di prova. La correzione esclude gli ID in `catalogoFermi` quando si costruiscono i mondi, si cercano i boss fuori dalle tappe, si raccolgono le parole dei minigiochi e si disegnano le costellazioni. La sospensione non cancella lo storico. Le prove in [mondi_intruso_lingue_test.dart](../../apps/gioco/test/mondi_intruso_lingue_test.dart) verificano anche il ripristino delle tappe e delle stelle. I dati di una partita già avviata non sono ricaricati in tempo reale.

## Lingue e difficoltà

I 25 titoli di tema e le 69 etichette di categoria e sottocategoria hanno una resa nelle cinque lingue aggiuntive. Le 385 schede internazionali dispongono delle traduzioni. «Larice», «estuario», «Appennini», «Po» e «Tevere» sono contrassegnati per il solo italiano e non entrano nei tre mondi iniziali.

Le difficoltà incluse sono 16 easy, 344 normal, 23 hard, 5 expert e 2 legendary. Tutti i livelli sono riconosciuti. Nessun errore certo di difficoltà è deducibile dai soli testi. Per esempio, «acqua» e «oro» hanno una stima iniziale hard e una stima easy nel file di analisi del server. Le fonti hanno metodi diversi. Le statistiche delle partite e gli aggiornamenti del server possono modificare il livello effettivo.

## Riferimenti locali

I dati sono in `apps/gioco/assets/dati`. Le regole editoriali sono in `strumenti/classifica_categorie.py`. Per i filtri sono stati esaminati `packages/motore_gioco/lib/src/catalogo.dart`, `apps/gioco/lib/servizi/dati.dart`, `categorie.dart`, `contenuti_lingua.dart` e le schermate `categorie.dart`, `allenamento_temi.dart`, `avventura.dart` e `minigiochi.dart`. Le stime di difficoltà sono in `contenuti/difficolta_analisi.json` e la loro applicazione è descritta in `worker.js` e `dati.dart`.
