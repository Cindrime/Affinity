# Punteggi di affinità dati da Mira — uguali nelle 6 lingue

## Come funziona nel gioco (13/12/2026, PR 418)
- Mira giudica una volta le coppie italiane: le 423 soluzioni del catalogo (più le 20 di prova) × 130 parole vicine
  (`candidati_catalogo.mjs`) + 40 parole che Mira stessa elenca. Punteggio = 0,542 C + 0,385 R + 0,010 K + 0,063 F.
- Le coppie sospette (punteggio alto senza nessun segnale nei dati, `sospette.mjs`, o lettere in comune con la
  soluzione) si richiedono a Mira con «sì/no»: le «no» scendono al 5% (montagna/forchetta, calcio/calzino).
- Mira traduce le parole italiane (≥ 40%) in en, es, pt-BR, fr, de: la parola tradotta prende **lo stesso numero**
  (albero/pino 96 = tree/pine 96). Controllo: le traduzioni delle soluzioni si confrontano con quelle degli enigmi.
- `applica.mjs` scrive `data/affinita/mira-<lingua>.json.gz` (una versione per tutte le lingue, per enigma).
  Dal 14/12/2026 sera (affinità estese, +4.000 parole per soluzione) scrive anche `mira-<lingua>.origine.json.gz`
  (da quale parola italiana viene ogni punteggio, solo per prove) e i file del SERVER `data/affinita/mira-srv/<lingua>/`
  (`testa.json` + 32 pezzi `p<n>.json.gz`, ogni enigma una stringa). Il Worker non legge mai il file intero (100-250 MB di
  memoria, errore 1102): legge solo il pezzo dell'enigma; all'app passa il file compresso così com'è.
- App e tornei usano la stessa regola (`eco/affinita_mira.js`, `packages/motore_gioco/lib/src/mira.dart`):
  parola giudicata = numero di Mira; altre parole dello stesso enigma = motore di base × scala (1 in italiano,
  0,3 nelle altre) al massimo 30%; enigmi senza punteggi = come prima.
- L'app scarica il file della sua lingua da `GET /api/affinita/mira/<lingua>`; interruttore unico «Affinità di Mira»
  (pannello › Interruttori): spento = tutte le lingue come prima. Il server lo accende solo se ci sono tutte e 6.
- Pod: `avvia_pod.sh` (llama.cpp + Mira base + `mira_catalogo.py`); dati via exec-pod: `mira_catalogo.py --pacchetto`
  → `spacchetta.py`, `--traduzioni` per le lingue. Prove: `prova.mjs`, `test/affinita_mira.test.mjs`, `mira_test.dart`.

## Dati del 14/12/2026 (300 parole per soluzione)
- Mira ha giudicato 126.900 coppie (423 soluzioni × 300 candidate, `candidati_300.json`, N4=150 TOT=300) più le 40
  parole che elenca da sola: 138.451 coppie, 0 mancanti. Le coppie che Mira non leggeva nei lotti da 30 si ripassano
  con `LOTTO=5`. Sul pod la fase si divide tra due Mira con `regia300.py` (A in ordine, C dal fondo, si fermano
  quando insieme coprono tutto).
- Verificate 5.633 coppie sospette (1.898 «no» → 5%). Traduzioni: 14.631 parole in en, es, pt, fr, de.
- Parole nuove (rucola & co.): 3.680 righe di `mira_parole.py vicine` + `equivalenti.py` (15 parole vicine per le
  304 senza equivalente nel vocabolario). Nuove con equivalente: it 1.314, en 107, es 203, pt 219, fr 181, de 455.
  6.052 coppie nuove × soluzioni giudicate da Mira.
- `verifica_copertura.mjs`: mancanti 0 in tutte e 6 le lingue. I dati grezzi restano nella cartella privata del progetto.

## Controlli automatici e vecchio motore tolto (14/12/2026)
Regola di Andrei: niente correzioni parola per parola, solo regole valide per tutto l'archivio e per le soluzioni future.
Le fa `applica.mjs` a ogni rigenerazione:
- **Vecchio motore cancellato come fonte dei punteggi in italiano**: le parole che Mira non ha giudicato per un enigma valgono 0
  (`SCALA.it = 0`), non più il vecchio archivio 30/30/25/10/5. Nelle altre lingue il ripiego resta quello dei vettori (× 0,3, ≤ 30%).
  Anche il server usa sempre Mira: partita classica dei registrati (`valutaIpotesi`), anteprima admin, rivali, duelli, tornei.
- **Parole vuote e codici di lingua**: articoli, preposizioni, ausiliari ecc. e «it/en/es/pt/fr/de» (Mira traduceva i nomi
  propri con il codice della lingua: shanghai → «es») si tolgono in tutte le lingue.
- **Coerenza tra lingue**: se in italiano la coppia è vicina nei vettori (≥ 0,4) ma nella lingua tradotta la parola non c'entra
  con la soluzione (coseno < 0), la traduzione è sbagliata o un omonimo: il numero non passa e la coppia va nel file
  `--ricontrollo` (o `RICONTROLLO=…`) per Mira.
- **Forme flesse** nelle altre lingue (plurali, -s/-es/-x/-e/-en…, con vettori vicini ≥ 0,6): stesso punteggio, il più alto.
- **Coda «da giudicare»**: ogni parola conosciuta che un giocatore scrive e che Mira non ha giudicato per quell'enigma finisce
  nel server (`mdg:` in Utenti), leggibile da `GET /api/affinita/mira-da-giudicare?k=…` (token admin o del pod).
- Errori che solo Mira può vedere (es. trattore/frangente, reno/rene: omonimi o parole lette male) restano al **passaggio
  automatico di Mira** sul pod: verifica sì/no delle coppie ≥ 50, coppie in `--ricontrollo`, coda «da giudicare», parole vicine
  delle soluzioni non ancora giudicate in ogni lingua, enigmi nuovi senza punteggi.
- Controllo dal server: workflow «Controlla affinità sul server» (`controlla_server.sh`).

# Prova su 20 soluzioni (13/12, prima del catalogo intero)

Mira (Qwen4-35B-A3B Q4_K_M, **modello base senza adattatore**) assegna a ogni parola candidata i 4 criteri del
documento «Motore di affinità» (C contestuale-semantico, R relazionale, K concettuale, F famiglia, 0-100);
il punteggio è `0,542 C + 0,385 R + 0,010 K + 0,063 F` (pesi del documento, non cambiati).

- `candidati.mjs` → `candidati20.json`: per ognuna delle 20 soluzioni di `affinita_4pesi/soluzioni20.json`,
  300 parole = 10 di prova (5 legate, 5 slegate) + prime 130 del modello a 4 pesi + prime per vettori + 50 comuni a caso.
- `punteggi_mira.py`: chiede a llama-server lotti di 30 parole (temperatura 0, seme 42, senza ragionamento). Ripetibile.
- `punteggi_mira_20.json`: risultati (punteggio combinato, intero) — 6.000 coppie, 13/12/2026.
- `confronta.mjs`: confronto con il modello attuale e con il modello a 4 pesi (PR 197).

## Esito (13/12/2026)

| Modello | Legate sopra le slegate | Media legate | Media slegate |
|---|---|---|---|
| Attuale (30/30/25/10/5) | 489/500 (97,8%) | 20,0% | 1,3% |
| Ripiego PR 193 | 97,0% (dalla sua prova) | – | – |
| 4 pesi PR 197 | 497/500 (99,4%) | 63,3% | 0,8% |
| **Mira** | **500/500 (100%)** | **88,8%** | 3,4% |

Le coppie senza dati, che il 4 pesi lasciava basse, con Mira salgono: albero/pino 1,9→96,5, ospedale/medico 7,2→96,1,
pino/albero 1,5→96,5, scuola/alunno 26,2→93,9, medico/ospedale 6,0→92,5.

Errori visti (da sapere prima di usarli): montagna/**forchetta 79**, calcio/**calzino 45** (somiglianza di suono),
gatto/cagnolino 91, chitarra/forchetta 17, pino/larino-arpino-ciotti 90+ (nomi di luoghi o cognomi presi per alberi).
Le forme della stessa parola (pini, querce, alberi) prendono 95-99: andrebbero trattate come la soluzione o tolte.
Mira è generosa: ~108 parole ≥50% su 300 candidate per soluzione.

## Tabella completa

| Soluzione | Parole legate: attuale / 4 pesi / Mira | Slegata più alta (att / 4p / Mira) | Prime 8 per Mira |
|---|---|---|---|
| albero | pino 1,8/1,9/96,0, foglia 9,2/87,6/88,0, ramo 26,7/89,9/86,0, radice 2,0/3,0/85,0, quercia 30,3/85,0/96,0 | 1,7 / 1,6 / 4,0 | pino 96, quercia 96, rami 96, pianta 96, bosco 96, alberi 96, abete 96, alloro 95 |
| quercia | foglia 2,7/4,5/86,0, bosco 2,8/6,2/83,0, ghianda 32,2/40,4/90,0, tronco 20,6/75,0/86,0, legno 30,4/85,0/78,0 | 1,7 / 1,1 / 4,0 | albero 96, querce 96, pino 95, cerro 94, platano 94, noce 92, arbore 91, ghianda 90 |
| foresta | pino 1,4/1,1/96,0, tronco 0,9/0,6/86,0, alberi 10,4/89,5/95,0, bosco 31,5/88,8/96,0, lupo 4,8/61,9/65,0 | 1,3 / 0,9 / 12,0 | foreste 99, pino 96, bosco 96, selva 96, albero 96, forestale 96, forest 96, forestali 96 |
| cane | guinzaglio 7,2/76,3/94,0, abbaiare 11,8/90,7/95,0, cuccia 10,9/89,7/90,0, osso 5,6/61,9/86,0, cucciolo 33,3/85,0/96,0 | 13,2 / 6,0 / 16,0 | cagnolino 98, cucciolo 96, cani 96, pitbull 96, cagnolina 96, can 96, abbaiare 95, guinzaglio 94 |
| gatto | micio 31,4/88,8/97,0, topo 14,1/91,4/79,0, felino 89,0/100,0/92,0, coda 4,8/54,2/64,0, baffi 1,6/1,2/60,0 | 1,5 / 1,0 / 5,0 | micio 97, gatti 96, gatta 95, felino 92, cagnolino 91, cani 88, cane 87, animale 87 |
| mare | onda 5,8/76,3/96,0, spiaggia 8,3/80,4/93,0, sale 3,9/46,3/83,0, pesce 5,6/66,7/87,0, barca 5,5/53,1/84,0 | 1,5 / 1,3 / 6,0 | mar 98, onda 96, onde 96, marine 96, oceano 96, mari 96, spiaggia 93, acqua 93 |
| pino | albero 1,8/1,5/96,0, pigna 32,1/40,4/89,0, abete 20,0/75,0/94,0, resina 1,2/0,8/84,0, bosco 2,4/3,7/84,0 | 1,9 / 1,5 / 5,0 | albero 96, pini 96, abete 94, arpino 93, larino 93, ciotti 92, quercia 90, lauro 90 |
| pane | forno 38,2/86,4/90,0, farina 62,3/100,0/94,0, lievito 62,6/100,0/88,0, panettiere 3,3/31,4/91,0, burro 53,5/100,0/84,0 | 2,2 / 3,1 / 2,0 | panino 96, pan 96, farina 94, focaccia 94, pizza 93, pizze 93, panini 93, panetti 92 |
| scuola | maestra 4,9/41,2/96,0, alunno 3,1/26,2/94,0, classe 34,8/62,6/92,0, compiti 3,9/41,2/90,0, lavagna 27,4/92,6/87,0 | 1,0 / 0,6 / 2,0 | maestra 96, scuole 96, studente 96, scolare 96, studenti 95, alunno 94, maestro 94, professori 94 |
| ospedale | medico 2,5/7,2/96,0, infermiere 2,8/10,6/96,0, malato 6,7/78,5/91,0, ambulanza 3,6/27,6/87,0, reparto 35,9/74,7/90,0 | 1,5 / 1,5 / 5,0 | ospedali 99, medico 96, infermiere 96, nosocomio 96, infermiera 96, ospedaliero 96, ospedaliera 96, policlinico 96 |
| chitarra | corda 31,6/39,9/90,0, musica 28,0/100,0/87,0, suonare 13,5/91,0/83,0, plettro 30,0/38,5/92,0, chitarrista 4,2/42,0/93,0 | 1,8 / 1,9 / 17,0 | chitarre 96, chitarrista 93, plettro 92, clarinetto 91, contrabbasso 91, corda 90, musiche 90, fisarmonica 89 |
| treno | binario 11,9/90,0/94,0, stazione 67,6/100,0/93,0, vagone 7,4/76,3/95,0, locomotiva 35,6/79,7/96,0, biglietto 6,2/70,5/87,0 | 1,4 / 1,3 / 4,0 | locomotiva 96, treni 96, ferroviarie 96, frecciarossa 96, vagone 95, trenino 95, binario 94, motrice 94 |
| pioggia | ombrello 57,7/92,6/91,0, nuvola 82,8/100,0/91,0, bagnato 5,3/61,9/84,0, temporale 28,2/92,6/95,0, goccia 36,2/79,7/93,0 | 1,3 / 1,0 / 16,0 | piogge 99, piove 98, piovere 98, acquazzoni 98, acquazzone 97, acqua 96, nubifragio 96, precipitazioni 96 |
| sole | luce 22,0/92,8/96,0, caldo 7,4/80,4/85,0, estate 4,4/49,5/74,0, raggio 10,7/90,0/85,0, tramonto 6,3/70,5/80,0 | 1,9 / 2,8 / 0,0 | luce 96, solare 96, sol 96, soleil 94, calore 92, alba 92, soleggiata 92, soleggiato 92 |
| libro | pagina 56,0/92,7/94,0, leggere 14,9/91,8/92,0, scrittore 6,0/66,7/90,0, biblioteca 82,7/100,0/88,0, romanzo 31,4/100,0/93,0 | 1,4 / 1,0 / 4,0 | libri 96, pagina 94, romanzo 93, lettura 93, leggere 92, dizionario 92, volume 92, libretto 92 |
| cucina | fornello 38,3/93,6/96,0, pentola 27,9/92,6/94,0, cuoco 58,8/92,6/91,0, ricetta 3,2/26,6/89,0, forno 2,7/11,7/94,0 | 1,6 / 1,5 / 4,0 | fornello 96, cuocere 96, cucinare 96, cucine 96, padella 95, culinaria 95, pentola 94, forno 94 |
| montagna | vetta 11,2/90,4/96,0, neve 8,8/84,5/87,0, roccia 2,5/9,6/83,0, sentiero 6,9/78,5/86,0, alpinista 2,8/16,9/90,0 | 1,6 / 1,4 / 79,0 | monte 97, vetta 96, alpi 96, dolomiti 96, appennini 96, everest 96, cima 96, montagne 96 |
| medico | ospedale 2,5/6,0/92,0, malattia 6,2/73,6/86,0, paziente 9,9/86,2/95,0, cura 4,9/56,3/89,0, visita 3,5/31,6/86,0 | 1,3 / 0,9 / 2,0 | medici 98, dottore 96, dottoressa 96, paziente 95, medicina 95, chirurgo 93, psichiatra 93, pediatri 93 |
| calcio | pallone 68,3/93,7/93,0, gol 57,9/92,6/92,0, partita 11,0/89,7/86,0, squadra 13,3/91,1/83,0, stadio 57,5/92,6/78,0 | 1,2 / 0,9 / 45,0 | calciatore 96, calcistica 96, calcistico 96, federcalcio 96, calcistiche 96, calciomercato 94, maradona 94, pallone 93 |
| insalata | lattuga 43,1/93,7/96,0, pomodoro 3,6/27,1/94,0, verdura 3,4/14,4/88,0, olio 9,4/86,2/81,0, ciotola 3,5/22,0/71,0 | 2,6 / 3,4 / 2,0 | insalate 98, lattuga 96, pomodoro 94, verdure 94, pomodori 92, peperoni 91, verdura 88, prezzemolo 88 |

attuale: legate sopra le slegate 489/500 (97,8%), media legate 20,0%, media slegate 1,3%
quattro: legate sopra le slegate 497/500 (99,4%), media legate 63,3%, media slegate 0,8%
mira: legate sopra le slegate 500/500 (100,0%), media legate 88,8%, media slegate 3,4%

## Più parole giudicate (18-19/12/2026, `piu_parole/`)

Passaggio su B300 (vLLM FP8, 256 richieste insieme, ~13.500 token/s scritti, ~55 gruppi/s, 7,30 $):
- `prepara.py` costruisce per ogni soluzione fino a 3.000 parole non ancora giudicate (parole di indizi e spiegazioni, parole che Mira stessa aveva elencato, parole fuori vocabolario, parole più usate) e la lista dei punteggi ≥50 sospetti da rigiudicare.
- `avvia.sh` gira sul pod (prima fascia, rigiudica, parole nuove, resto, controllo, uscita compressa con MD5); `controlla.py` conta lotti attesi/presenti/mancanti.
- Esito: 9.933.000 coppie (66.220 lotti, 0 mancanti), 644.157 rigiudicate (247.290 cambiate, 28.975 tolte), 17.328 parole sconosciute riconosciute su 28.714.
- Le liste di ingresso e le uscite del pod stanno nella cartella privata del progetto (`allusive-affinita-mira/piu_parole_20261218/`), non nella repo.
### Secondo giro (19/12/2026)

Seconda B300 (00:52-03:50 UTC, ~27,5 $), stessa Mira e stesse impostazioni:
- `prepara.py` con `CODA=1 GIA=… NUOVE_FATTE=… ZERI=60 ZERI_LINGUE=150 RIG=0` scrive per ogni lingua la maschera delle parole del vocabolario mai mandate (`coda_<l>.npy`) e gli «zeri»: parole vicine per vettori, o forti nella stessa soluzione in un'altra lingua, ma senza punteggio.
- Sul pod `espandi.py` ricostruisce l'elenco completo (in ordine di frequenza, fino a 3.000 parole per soluzione oltre al primo giro), `avvia2.sh` lancia zeri, parole nuove e resto fino alla scadenza, `blocchi.sh` salva l'uscita a blocchi ogni 10 minuti, `estendi2.sh` allunga l'elenco se Mira finisce prima.
- Esito: 95.191.650 coppie (634.611 lotti su 662.200, fermati alla scadenza in ordine: 0 mancanti), 192.528 zeri rigiudicati (93.276 con un legame), ~60 lotti/s, 10.000-15.000 token/s scritti, 40.000-55.000 letti.
- Nel gioco entrano del secondo giro solo i legami da 20 in su (`MINIMO=20`): l'85% dei voti nuovi è 10-19 («legame debole» tra parole comuni) e tenerli tutti triplicherebbe il file che il telefono scarica e legge intero.
- Ingressi e uscite: `allusive-affinita-mira/piu_parole_20261219/` (cartella privata).

- Rigenerare (dati in uso): `MINIMO=20 bash strumenti/affinita_mira/piu_parole/rigenera.sh <…>/piu_parole_20261218 <…>/piu_parole_20261219/uscita`.

## Tutti i legami letti dal server (19/12/2026 pomeriggio)
Andrei: «tutti i legami letti dal server; se sei offline quelli scaricati».
- I voti sotto `MINIMO` del secondo giro non si buttano più: `rigenera.sh` li passa ad `applica.mjs --solo-server` e finiscono
  **solo nei pezzi del server** (`mira-srv`), non nel file del telefono (che resta ~17 MB). Riempiono solo le parole senza numero.
  Esito 19/12: 14,2 milioni di legami in più (it 2.828.311, en 2.921.542, es 1.842.122, pt 2.051.411, fr 1.946.681, de 2.659.804).
  `SOLO_APP=1` = come prima (deboli buttati).
- Pezzi del server: 128 (prima 32), così ogni pezzo resta ~0,7-2 MB in memoria. `ridividi_srv.mjs` ridivide senza rifare tutto.
- `GET /api/affinita/mira/<lingua>/enigma/<id>` → `{ formato, versione, lingua, id, scala, tetto, righe }` (righe = "\nparola\tcentesimi…",
  tutti i legami dell'enigma; null = enigma senza punteggi). 404 se spenti «Affinità di Mira» o «Legami di affinità dal server».
- App (`dati.dart` › `preparaLegamiDalServer`): all'inizio di ogni partita chiede i legami dell'enigma, li salva sul telefono
  (`mira-enigmi-v1/<lingua>/<versione>-<id>.json`) e li mette nel motore sopra il file scaricato (`PunteggiMira.mettiDalServer`).
  Al primo tentativo aspetta al massimo 2,5 s. Senza rete: legami già salvati di quell'enigma, sennò il file scaricato.
- Anche il server (tornei, classica dei registrati, rivali) legge i pezzi, quindi usa già tutti i legami.
