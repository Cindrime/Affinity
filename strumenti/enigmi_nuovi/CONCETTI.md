# Allusive · 15.000 concetti per Mira

[Catalogo JSON](concetti_15000.json) · [Esportatore offline](lotto_mira.py) · [Regole editoriali](regole.md)

Una riga corrisponde a un significato con una risposta per ciascuna delle sei lingue. Per esempio, nella prima riga «ago» indica lo strumento per cucire. La cruna lo distingue dall'ago della bussola e da quello di un pino. Il senso italiano serve a Mira durante la scrittura. Il solutore di prova vede soltanto gli indizi.

**Il punto di partenza consigliato è il lotto 1**. Le venti proposte sono state scelte per varietà e copertura diretta. La generazione di indizi, le spiegazioni e l'approvazione restano fasi successive.

## Lotto 1

| Italiano | Inglese | Spagnolo | Portoghese BR | Francese | Tedesco | Senso per Mira |
|---|---|---|---|---|---|---|
| ago | needle | aguja | agulha | aiguille | Nadel | Strumento appuntito con una cruna per cucire |
| gabbiano | seagull | gaviota | gaivota | mouette | Möwe | Uccello comune sulle coste che plana sul mare e si nutre anche nei porti |
| nascondere | hide | esconder | esconder | cacher | verstecken | Mettere qualcosa dove non si possa vedere facilmente |
| salmone | salmon | salmón | salmão | saumon | Lachs | Pesce dalla carne rosata che in molte popolazioni risale i fiumi per riprodursi |
| dubbio | doubt | duda | dúvida | doute | Zweifel | Incertezza che nasce quando più possibilità sembrano plausibili |
| tavolozza | palette | paleta | paleta | palette | Palette | Tavoletta sulla quale il pittore mescola i colori |
| trofeo | trophy | trofeo | troféu | trophée | Trophäe | Oggetto simbolico, spesso una coppa, consegnato al vincitore di una gara |
| asteroide | asteroid | asteroide | asteroide | astéroïde | Asteroid | Piccolo corpo del sistema solare, spesso roccioso o metallico, in orbita attorno al Sole |
| gelsomino | jasmine | jazmín | jasmim | jasmin | Jasmin | Pianta spesso rampicante dai fiori stellati noti per il profumo intenso |
| monologo | monologue | monólogo | monólogo | monologue | Monolog | Discorso affidato a un solo personaggio senza alternanza di battute con altri |
| profumo | perfume | perfume | perfume | parfum | Parfüm | Miscela di essenze aromatiche da applicare sulla pelle |
| pedaggio | toll | peaje | pedágio | péage | Maut | Somma pagata per percorrere una strada o attraversare un ponte o una galleria |
| vertigine | vertigo | vértigo | vertigem | vertige | Schwindel | Sensazione ingannevole che l'ambiente intorno stia girando |
| sciame | swarm | enjambre | enxame | essaim | Schwarm | Gruppo di insetti in movimento, come le api che seguono una regina in cerca di casa |
| termosifone | radiator | radiador | radiador | radiateur | Heizkörper | Elemento di un impianto che diffonde calore nella stanza |
| anticorpo | antibody | anticuerpo | anticorpo | anticorps | Antikörper | Proteina del sistema immunitario che riconosce e lega un bersaglio specifico |
| prefazione | preface | prefacio | prefácio | préface | Vorwort | Testo introduttivo che presenta un'opera e ne illustra la genesi o gli obiettivi |
| tibia | tibia | tibia | tíbia | tibia | Schienbein | Osso della gamba che sostiene gran parte del peso tra ginocchio e caviglia |
| acustica | acoustics | acústica | acústica | acoustique | Akustik | Ramo della fisica che studia la produzione e la propagazione del suono |
| antologia | anthology | antología | antologia | anthologie | Anthologie | Raccolta di testi selezionati secondo un tema, un genere o un periodo |

## In produzione

Sul pod `crea_ora_mira.py` («Crea enigmi ora» e produzione automatica) prende da solo i prossimi concetti liberi, in ordine dal lotto 1, tramite `strumenti/mira/concetti.py`. Salta le risposte già presenti, in ognuna delle sei lingue, nel catalogo, tra gli enigmi del server e in «Da approvare». Il server ricorda i concetti già provati. Usa solo le schede intere (2.619); `CREA_CONCETTI_COMPOSTI=1` ammette anche le espressioni composte. L'interruttore è «Concetti pronti per Mira».

## Preparare la prova

Dalla radice del repository, con Python 3 e cartelle di destinazione ancora inesistenti, si possono preparare due lotti distinti.

~~~sh
python3 -B strumenti/enigmi_nuovi/lotto_mira.py /tmp/allusive-001 --lotto 1
python3 -B strumenti/enigmi_nuovi/lotto_mira.py /tmp/allusive-002 --lotto 2 --escludi /tmp/allusive-001
~~~

Ogni cartella contiene il proprio `codice/parole_nuove.json`, la configurazione e gli script del ramo per la prova W1. L'esportatore si limita a creare i file. Non contatta servizi, non attiva GPU e non invia nulla al pannello. L'elenco storico di 179 parole e i file in coda rimangono invariati.

- `--lotto` seleziona un gruppo numerato da 1 a 750. I lotti 1–130 hanno soltanto forme intere, i lotti 131–287 comprendono espressioni composte. Dal 288 almeno una scheda del gruppo richiede verifica lessicale.
- In alternativa, `--numero` seleziona da 4 a 100 schede, 20 per impostazione iniziale. Ripetere `--escludi CARTELLA` per ogni gruppo già estratto. Conservare le cartelle, perché l'esportatore non tiene uno storico esterno. Se si usano i numeri fissi, tenere traccia dell'ultimo lotto completato e dei tentativi interrotti.
- `--includi-riserva` permette di esaminare anche schede con lacune. Per esempio, `python3 -B strumenti/enigmi_nuovi/lotto_mira.py /tmp/allusive-750 --lotto 750 --includi-riserva`.
- Per una futura prova W1 su un ambiente già predisposto utilizzare il `prova_enigmi.py` della cartella esportata con gli argomenti documentati nello script e le variabili W1 `V3_FEEDBACK=1`, `V3_FEEDBACK_N=2` e `V3_MAX_TOKEN_GEN=24000`. In alternativa `avvia_w1.sh` prende da solo i prossimi concetti liberi dal lotto 1 (`CONCETTI=200`). Verificare sempre configurazione, costi e autorizzazione prima di avviare il modello.
- Riesaminare i risultati di `pronti.json`, comprese le varianti accettate, prima di proporre l'importazione. Ricontrollare le sovrapposizioni se il catalogo o le code sono cambiati dopo questa fotografia.

## Come leggere la copertura

Le 90.000 forme sono presenti nel catalogo. Il campo `lessico` descrive un controllo separato sui vocabolari locali del gioco alla revisione `f3927c84`. La presenza di un termine non garantisce che l'affinità sia buona o che la parola venga indovinata.

| Stato della scheda | Concetti | Criterio |
|---|---:|---|
| Intera | 2.619 | Tutte le forme, in minuscolo, compaiono direttamente nei sei vocabolari |
| Con espressioni composte | 3.132 | Almeno una forma viene verificata per componenti e nessuna lingua ha lacune |
| Riserva con una sola lingua da verificare | 4.230 | Cinque lingue coperte, per 3.589 schede manca soltanto la copertura completa in tedesco |
| Altra riserva | 5.019 | Due o più lingue con lacune, incluse 890 schede senza copertura completa in alcuna lingua |

Per le espressioni composte vengono controllati i termini separati da spazi di almeno due caratteri. `parziale` indica che ne è stato trovato soltanto un sottoinsieme, `assente` che non ne è stato trovato alcuno. Le 5.751 schede con copertura completa sono accessibili senza opzioni speciali. I valori sono una fotografia, da ricalcolare se cambiano i vocabolari.

## Fonti e criteri editoriali

- 2.852 schede sono state scritte per questa raccolta. Gli ID locali hanno due lettere e cifre. Le altre 12.148 derivano da voci distinte di [Wikidata](https://www.wikidata.org/wiki/Wikidata:Licensing), dati strutturati CC0. Per rintracciarle usare l'ID numerico preceduto da Q, per esempio [Q3863](https://www.wikidata.org/wiki/Q3863). Alcune forme sono state adattate, anche per il portoghese brasiliano.
- Estrazioni [permutans/wikidata-labels](https://huggingface.co/datasets/permutans/wikidata-labels/tree/51005b1a1495beae6371838584ad73eaf170ebc9) e [permutans/wikidata-descriptions](https://huggingface.co/datasets/permutans/wikidata-descriptions/tree/b5b1f423471dd0ad1fd15ac485c25eebbbe61fba). Si sono usate le etichette delle sei lingue e, se adatte, quelle brasiliane. Descrizioni italiane per il significato, inglesi come ulteriore filtro di selezione. Le glosse originali o riscritte sono 5.712, incluse quelle delle schede locali. Le schede Q con glossa riscritta hanno `glossaOriginale` attivo.
- Le forme sono state controllate per lunghezza, caratteri, alfabeto Mira e unicità in ogni lingua. Due chiavi di confronto coprono differenze di maiuscole, accenti, spazi, apostrofi, legature e gli articoli riconosciuti da Mira. La selezione ha escluso risposte e varianti registrate negli archivi locali, proposte e liste pregresse, comprese le parole di introduzione e i capitoli Detective disponibili. Le code del server in tempo reale non sono state consultate.
- Le corrispondenze tra lingue sono state controllate automaticamente e a campione. Una revisione editoriale madrelingua resta opportuna, soprattutto per i termini specialistici, i prestiti e le varianti regionali. La normalizzazione non riconosce automaticamente tutti i sinonimi o i plurali. `portata` indica l'obiettivo internazionale, da confermare sugli indizi.
- I 750 lotti sono costituiti da 20 schede ciascuno, con almeno 4 difficili o esperte e al massimo 6 della stessa categoria. Le 28 categorie e i temi sono proposte editoriali, anche per argomenti esterni alla rotazione attiva del Daily. La difficoltà è stimata in base alla rarità, alla lunghezza, al tipo di concetto e alla distribuzione nei lotti. I dati dei giocatori potranno correggerla.
- La generazione V3 verifica le sei risposte richieste per le nuove schede, conserva l'ID del concetto e tiene la forma principale al primo posto. Scarta le risposte alternative di tentativi rifiutati. I file precedenti privi del nuovo senso mantengono il comportamento preesistente.

## Verifiche locali

~~~sh
python3 -B -m unittest discover -s test -p 'test_*mira.py'
node --import ./test/registra.mjs --test test/mira_import.test.mjs test/traduzioni_enigmi.test.mjs test/qa_catalogo_modalita_lingue.test.mjs test/catalogo.test.mjs
~~~

I test passano i 15.000 ingressi attraverso il lettore di Mira con risposte simulate, verificano i vincoli sui lotti e ricalcolano la copertura. Riproducono anche un cambio della risposta portoghese e un secondo tentativo dopo un rifiuto. La qualità degli enigmi e la resa di generazione si misurano con una prova separata del modello.
