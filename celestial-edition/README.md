# Allusive · Celestial Edition

Materiali di riferimento per il porting Flutter. Il riferimento per l'interfaccia è il prototipo nel browser. Il comportamento reale di account, rete, premi, cataloghi, interruttori e acquisti resta quello dell'app. La base di confronto è Cindrime/Affinity al commit `db4998fe946eb52f75d2e6574b0e7a2adb3582d1`. Verificare anche le modifiche successive sul ramo scelto per l'integrazione.

## Per Claude

Il ramo `codex/allusive-celestial-edition` contiene la versione completa del prototipo. Le modifiche rispetto alla base riguardano questa cartella e il registro del progetto. Per valutare il porting, confrontare con il Flutter aggiornato prima di integrare.

1. Aprire [la mappa delle schermate](web/studio/registro.csv) e [le verifiche](web/studio/verifiche.txt).
2. Consultare [i moduli web](web/mod/), [le schermate di riferimento](web/studio/viste/) e [le tavole animate](tavole/).
3. Per grafica e musica, confrontare [l'inventario delle risorse](risorse.csv) con [l'indice audio](album.json).

Le diciture di revisione privata nei materiali descrivono l'anteprima originale. La pubblicazione dei sorgenti su questo ramo è separata dalla distribuzione dell'app.

## Apertura

Nella cartella `celestial-edition` della copia completa avviare un server locale.

```sh
python3 -m http.server 3030 --bind 127.0.0.1
```

- [Gioco](http://127.0.0.1:3030/web/#benvenuto) e [Home](http://127.0.0.1:3030/web/#home)
- [Atlante navigabile e clip di revisione](http://127.0.0.1:3030/web/studio/)
- [Sistema visivo](http://127.0.0.1:3030/web/#stile)
- [La caduta del Corvo](http://127.0.0.1:3030/web/#indagine?corvo) · episodio 1 dal catalogo italiano, sei capitoli e 17 indizi
- [Party TV](http://127.0.0.1:3030/web/#party-tv)
- [Venti tavole e tre prototipi precedenti](http://127.0.0.1:3030/tavole/)

La versione leggera per la lettura del codice esclude i contenuti multimediali. Per aprire il prototipo usare la versione completa.

## Come orientarsi

| Riferimento | Contenuto |
| --- | --- |
| `web/studio/registro.csv` | 162 destinazioni e relativi file in `apps/gioco/lib/schermate/`. Le destinazioni comprendono stati e prove. |
| `web/studio/viste/<destinazione>.jpg` | Immagini del browser per il confronto visivo |
| `web/studio/verifiche.txt` | Verifiche precedenti, limiti e simulazioni per sezione |
| `web/base.css`, `web/core.js` | Colori, caratteri, comandi condivisi, audio, navigazione e stato locale |
| `web/mod/root.*`, `web/mod/sfera.*` | Ingresso, Home, partita e risultati |
| `web/mod/mondi.*`, `web/mod/giochi.*` | Storie, Detective, Avventura e minigiochi |
| `web/mod/sfide.*`, `web/mod/festa.*` | Online simulato, stanze, Party e TV |
| `web/mod/corte.*`, `web/mod/admin.*` | Social, profilo, negozio e simulazioni di amministrazione |
| `risorse.csv` | Dimensione e SHA-256 dei file. L'ultima colonna indica una copia identica già presente nel repository di riferimento. |
| `album.json` | 24 tracce e varianti, autore o provenienza, posizione del file e durata. Alcune sono alternative all'audio in uso. |
| `web/studio/App-Store.txt` | Limiti delle bozze e note per la futura registrazione su iPhone |

## Passaggio a Claude

Prima di implementare, confronta il codice Flutter attuale con il registro e identifica le differenze per schermata. Mantieni il marchio A, la Home fissa, i testi compatti e le orbite di sblocco. Le tavole precedenti documentano l'ideazione. Se divergono dal gioco nel browser, usa come riferimento `web/`.

Per il porting usa widget Flutter e i servizi già attivi nell'app. Conserva le stringhe localizzate e la gestione dell'accessibilità. Riutilizza le risorse coincidenti indicate in `risorse.csv`. Il CSV copre il materiale del pacchetto completo, esclusi il CSV stesso e questa guida.

Il prototipo è locale. Saldi, avversari, risultati, salvataggi, amministrazione, lessico di prova e comunicazioni fra schede servono alla dimostrazione. Evita di trasferirli nei servizi reali. Mantieni il motore delle affinità di Mira. Nel caso del Corvo usa il catalogo reale, senza duplicare gli enigmi dimostrativi nel catalogo pubblicato.

Per il primo confronto controlla 320 × 568 e 430 × 932. Prova tastiera, ripresa a metà caso, rete interrotta, riduzione movimento, passaggio in background e ritorno. Per la Party verifica il tabellone reale e i telefoni su dispositivi distinti. Consumi e temperatura richiedono un telefono fisico.

Questa consegna conserva separati i materiali di riferimento. Nessuna integrazione Flutter, pubblicazione, build iOS o operazione su produzione è inclusa. Per pubblicare, verificare i diritti dei brani e sostituire le bozze App Store con riprese e immagini della versione nativa effettiva.
