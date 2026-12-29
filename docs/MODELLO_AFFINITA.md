# Allusive · R8 sul dispositivo

Base `bcbb099859747c1cb5947c6052bbe5350c28373d`, ramo locale `codex/r8-ios-local`.
Il pacchetto software esclude pesi e credenziali. Per applicare la patch in un checkout pulito della base usare
`git switch -c codex/r8-ios-local bcbb099859747c1cb5947c6052bbe5350c28373d`,
`git apply --check R8.patch` e `git apply R8.patch`. Nessun deploy automatico è necessario per le prove locali.

## Percorso di gioco

Solo classico interno iOS con ALLUSIVE_R8_INTERNO=true. Risposte esatte e varianti, equivalenze, correzioni, Mira e stime note restano al motore attuale. Le partite con taratura privata italiana registrata, duelli, tornei, Daily, classifiche e allenamento restano esclusi. Non si accettano voti del telefono in percorsi competitivi. La versione è immutabile nella build. Gli interruttori restano operativi.

Per gli account registrati il backend deve annunciare la versione tramite /api/affinita/disponibilita. Solo in staging isolato impostare R8_CACHE_INTERNA=r8-ed-0c5aabc982f7-v1. Il gioco consulta /api/acc/r8-solo prima del calcolo. Il Worker risolve la soluzione dal catalogo, valida lingua, dizionario e risposte esatte, controlla prima le tabelle e salva la prima proposta in transazione nel Durable Object Utenti. Chiave globale direzionale per versione, lingua (pt-BR → pt), soluzione NFC e parola. Nessuna fusione di omonimi tra lingue. Le equivalenze revisionate hanno sempre priorità. Limiti per account di 60 operazioni al minuto e 4096 nuove proposte per versione. Nessuna promozione automatica delle proposte in voti verificati. Un client alterato può falsare una proposta Solo condivisa. Per autorizzare altri usi serve una convalida indipendente.

Ospiti, rete assente o timeout del lookup dopo 500 ms usano la copia SQLite e il modello locale. Su errore o oltre 3 s resta la valutazione precedente, il lavoro nativo già partito può concludersi in cache. La sincronizzazione riprova al prossimo incontro della coppia. Due dispositivi simultanei possono calcolare la stessa coppia prima del primo salvataggio. Sul singolo dispositivo la coda seriale rilegge SQLite. Nessun servizio di inferenza.

## Preparazione privata

Usare una cartella privata nuova fuori dalla repo e un ambiente Python 3.12. Il test ha usato torch 2.8.0 CPU, transformers 5.27.1, tokenizers 0.23.3, numpy 2.6.0, SQLite 3.53.1 e safetensors. R8_ORIGINAL è la cartella dei 17 originali già verificati, APP è il percorso assoluto di apps/gioco. Il confezionatore controlla il digest dei 14 file usati, legge solo file locali e produce mobile. La base deve contenere i vocabolari, i composti e il catalogo. Una diversa versione SQLite può cambiare il digest. In caso di differenza fermarsi e verificare l'origine.

```sh
python3 "$APP/r8/pack.py" weights tokens
python3 "$APP/r8/check.py" "$PWD/mobile"
sh "$APP/r8/prepare.sh" "$PWD/mobile"
```

Sul Mac privato prima di flutter pub get predisporre iOS come nel workflow. Compilare la prova di parità dalla directory apps/gioco.

```sh
xcrun clang++ -std=c++17 -O3 r8/ios/Classes/R8.cpp r8/fixture.cpp -framework Accelerate -lsqlite3 -o "$TMPDIR/r8-fixture"
"$TMPDIR/r8-fixture" r8/ios/R8.bundle
flutter test integration_test/r8_iphone_test.dart --dart-define=ALLUSIVE_R8_INTERNO=true -d "$DEVICE_ID"
```

La seconda prova richiede un'installazione pulita. Per un test dell'app completa su iPhone 14 Pro Max chiudere forzatamente il gioco, attivare la modalità aereo, riaprire Impostazioni e toccare **Prova R8 offline · IT**. Copia riporta build, versione, sorgente, millisecondi e memoria prima/dopo. Il successo richiede quattro codifiche e due teste, scarta i risultati già presenti. Dieci coppie sono state controllate contro le due tabelle del commit base. Il telefono offline non può verificare variazioni successive del server. La modalità aereo e il force-quit sono condizioni manuali. Per picco di memoria, consumo e temperatura dell'intera app usare Instruments sul dispositivo. Ripetere nel percorso Solo con rete e staging verificando il riuso dopo riavvio e da un secondo account.

Il workflow pubblica-store con r8_interno e ios richiede il ramo indicato e la directory privata mobile in RUNNER_TEMP/allusive-private già disponibile al Mac effimero. Non esiste qui un canale di consegna configurato al runner. Il controllo blocca il flusso se mancano gli asset. Prima dell'upload verificare sul dispositivo i test indicati. L'export è per TestFlight interno. Una copia installata contiene pesi estraibili, quindi limitare i tester autorizzati. Nessun invio effettuato.

## Risultati locali

`node --import ./test/registra.mjs --test test/{r8_mobile,interruttori,affinita_mira,composti,duello_lingue,server_tornei_daily_classifica}.test.mjs` da Bash nella radice.

R8 e usa Bekko con ModernBERT e pooling medio, d usa Harrier con Qwen3 e ultimo token. I tokenizer originali sono applicati in fase di confezionamento. Le 572.991 voci sono indicizzate, fuori indice si usa il motore precedente. Servono nuovi indici per nuove parole. Per R9 verificare architetture, pool, formati e checkpoint e aggiornare impronte, versione e prove prima di usarlo.

Confronto reale su Linux, prime cinque parole del primo gruppo di ciascuna lingua del secondo campione cieco, 30 su 600. Scarto assoluto medio C++ rispetto a PyTorch 0,000020, massimo 0,000094 punti. Mediana del calcolo completo 3121 ms con alcune soluzioni già codificate e altri processi attivi. Le prove di parità separate restituiscono 73,407520 IT e 17,805224 pt-BR. Il solo head dei due modelli sui medesimi vettori ha restituito i valori originali nelle due coppie provate, mediane 79,6 e 74,9 ms su dieci ripetizioni. La cache vettori locale ha un limite indicativo di 16 MiB. Una tabella completa di vettori FP32 aggiungerebbe 2.640.342.528 byte prima degli indici. I tre file effettivi occupano 1.845.031.392 byte.

Esperimento di quantizzazione per riga INT8 sulle matrici del solo encoder Harrier, 598.134.176 byte per la parte sperimentale. Scarto dal completo medio 0,119 e massimo 0,431. Con solo Bekko 3,069 e 10,969. Fra le 28 coppie con voto utilizzabile, errore medio assoluto contro i voti 14,43 completo, 14,43 INT8, 14,24 piccolo. Confronti ordinati correttamente su 50 senza pari merito rispettivamente 40, 40, 42. Il campione ridotto non dimostra una superiorità o equivalenza. Rimane la media dei due modelli originali. Nessuna misura iPhone o convalida TestFlight.

## Candidato R9

Confrontate le 17 impronte originali sul pod autorizzato. Undici coincidono con R8, cambiano due teste, due file safetensors e due rotazioni. R8_RELEASE=r9 abilita il controllo del nuovo manifesto e indirizza il confezionamento a mobile-r9-experimental. La firma R8 rifiuta pesi diversi. Nessuna prova numerica R9 eseguita.

## Prova dalla partita ordinaria

Su installazione pulita interna, con lingua italiana e senza account, chiudere forzatamente l’app e riaprirla in modalità aereo. Entrare nel primo enigma Solo, senza passare dalla diagnostica. Inviare **pianoforte**, aspettare la risposta, poi **marciapiede**. Toccare il tachimetro in alto e copiare il rapporto. La prova automatica usa gli stessi callback della tastiera in SchermataPartita, con il catalogo e il motore di Gioco.carica. Su iPhone eseguire separatamente dalle prove di parità, su dati puliti.

`flutter test integration_test/r8_solo_test.dart --dart-define=ALLUSIVE_R8_INTERNO=true -d "$DEVICE_ID"`

Il cronometro parte da Invia prima della valutazione di base e comprende la lettura eventuale dal server, il ponte nativo e la registrazione in Partita.prova. Il test richiede due risposte native-ed valide entro 3.000 ms. Cold indica i due modelli ancora da aprire e quattro codifiche. Warm indica i modelli già caricati e due codifiche per la nuova ipotesi. Nessuna forzatura della sorgente. Timeout, base, risposta esatta, voto noto, cache di coppia, ripetizione e calcolo delle sole teste non provano questo percorso. La nuova soglia vale anche per il pulsante in Impostazioni. Una risposta tardiva può alimentare SQLite, senza trasformare in successo il tentativo scaduto. Una chiusura forzata non svuota necessariamente la cache di lettura del sistema.

## Copertura dei token nella build

L’indice richiede la presenza di entrambe le stringhe nella lingua selezionata. Tutte le voci non vuote dei sei vocabolari, tutti i composti dei sei elenchi e le 10 soluzioni Solo per lingua sono presenti nella revisione controllata. La copertura reale dipende anche dal riconoscimento iniziale e dalle priorità. Le parole fuori indice aggiunte dopo il confezionamento usano la valutazione esistente, compreso il caso di parola sconosciuta. Il canale nativo segnala dictionary se viene raggiunto. Nessuna inferenza remota.

| Lingua | Voci indicizzate | Vocabolario | Composti |
|---|---:|---:|---:|
| IT | 96202 | 80057 | 12023 |
| EN | 95906 | 80058 | 13937 |
| ES | 96029 | 80093 | 13624 |
| PT-BR | 95716 | 80122 | 13243 |
| FR | 96431 | 80071 | 13932 |
| DE | 92707 | 80173 | 7161 |

Con R8_ORIGINAL impostato, `python3 r8/test_tokenizer.py "$R8_PRIVATE_DIR"` verifica il motore Rust di tokenizers usando i due grafi originali caricati una sola volta. Su Linux, 5909 voci campionate ogni 97 righe, nessuna differenza negli ID. La mediana per entrambi gli encoder era fra 31 e 39 microsecondi dopo un avvio di 4,83 s, con picco RSS del processo di circa 402 MiB e 45.786.889 byte di file JSON. È fattibile tenere un'istanza per modello e riusarla. Va misurata su iOS prima dell'inclusione. La build attuale usa SQLite. Per nuove parole riconosciute servirebbe un aggiornamento dell'indice o un tokenizer locale, con lo stesso controllo del dizionario e indice di testa assente (-1) per le parole nuove.

## Misure di sviluppo del calcolo in coppia

Il codice nativo effettua un solo passaggio sulle matrici per soluzione e ipotesi quando entrambi i vettori mancano. Le posizioni ripartono da zero e le due sequenze non possono prestarsi attenzione. Le conversioni FP16 riusano un buffer per rete. Su 30 coppie in sei lingue lo scarto assoluto massimo rispetto al riferimento originale è 0,000093 punti. La differenza massima rispetto alle chiamate separate è 0,000002 punti.

Il test Linux del nucleo nativo è distinto dal test iPhone. Tre processi nuovi, dopo aver richiesto al sistema il rilascio delle pagine dei file del modello con POSIX_FADV_DONTNEED. Un thread OpenBLAS. Entrambi i modelli reali, voce di soluzione del primo enigma e gli stessi due tentativi della prova Solo. I tempi includono l'apertura degli indici e dei modelli al primo tentativo e il riuso del vettore di soluzione al secondo. Escludono il rendering, il ponte Flutter e l'archivio server.

| Tentativo | Prova 1 | Prova 2 | Prova 3 | Entro 3 s |
|---|---:|---:|---:|---:|
| Pianoforte, primo calcolo | 4969 ms | 4087 ms | 2465 ms | 1/3 |
| Marciapiede, soluzione già codificata | 1266 ms | 1365 ms | 1146 ms | 3/3 |

Non è dimostrato il rispetto dei tre secondi a freddo. Solo le misure sul dispositivo dell'intera app possono convalidare il requisito.
