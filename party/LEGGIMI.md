# Allusive Party: come si inventano le serate

Allusive Party è il gioco per le serate tra amici: la **TV** (o un PC) fa da tabellone su `cindrime.eu/party`,
gli amici giocano dal **telefono** col QR, dal browser, senza app né account.

**Per cambiare le serate si tocca SOLO `party/formati.json`.** Il motore (`eco/party_motore.js`),
il server (`eco/party.js`) e le pagine (`party/index.html`, `party/party.js`, `party/party.css`) non vanno toccati
per i contenuti. Dopo ogni modifica: `node --import ./test/registra.mjs --test test/party.test.mjs`
(controlla anche che il file sia valido: tipi esistenti, testi non vuoti, nessun campo sconosciuto importante).

## Varietà nelle rivincite

L'interruttore `funzioni.varieta_party` si applica alla creazione della stanza. Il motore ricorda fino a 96 testi recenti prima della sostituzione dei nomi. Alla rivincita nella stessa stanza privilegia i testi ancora da vedere. Esaurita una lista, riparte a sorte dalla metà meno recente. Con un solo testo la ripetizione resta inevitabile. Per dare più varietà a un round conviene quindi offrire più alternative in `temi` o `spunti`.

Impostore e Traditore privilegiano chi ha ricoperto meno spesso il ruolo di recente. Tutti i partecipanti collegati conservano una possibilità. Con meno di tre telefoni attivi prima del gioco si salta la prova segreta. Lo storico resta nella stanza e non compare sui dispositivi.

## Struttura del file

```jsonc
{
  "predefinita": "classica",          // serata proposta per prima nella sala d'attesa
  "opzioni": [ { "id": "sfide", "nome": "Sfide tra amici", "descrizione": "…" } ],  // interruttori che il capo può spegnere
  "serate": [ { "id": "…", "nome": "…", "descrizione": "…", "durata": "circa 25 minuti", "minimo": 2, "round": [ … ] } ],
  "temi":    [ "Qualcosa di freddo", … ],          // per i round telepatia (se il round non ha i suoi "temi")
  "spunti":  [ "Inventa il titolo di un film su «{parola}»", … ],  // per i round scrivi_vota
  "momenti": { "sfide": [ "{ultimo} imita un animale per 10 secondi", … ] },  // liste per i round momento
  "titoli":  [ { "nome": "✨ Il Poeta", "stat": "migliorePct", "testo": "{nome}: «{parola}»" } ]  // premi di fine serata
}
```

## Campi validi per OGNI round

| campo | cosa fa | predefinito |
|---|---|---|
| `tipo` | uno dei 14 tipi qui sotto | (obbligatorio) |
| `titolo`, `testo` | cosa dice la TV quando presenta il round (accetta `{primo}`, `{ultimo}`, `{secondo}`, `{casuale}`, `{capo}`) | |
| `presentaSecondi` | quanto resta la presentazione (0 = niente presentazione) | 4–15 s in base al testo |
| `svelaSecondi`, `classificaSecondi` | durata dello svelamento e della classifica dopo il round | 5–24 s e 4–12 s |
| `classifica` | `false` = niente classifica dopo questo round | true |
| `moltiplicatore` | punti del round × questo numero (es. 2 nel gran finale) | 1 |
| `minGiocatori` | il round si salta se ci sono meno giocatori | 0 |
| `opzione` | id di una voce di `opzioni`: se il capo la spegne il round si salta | |
| `aspetto` | nome di stile per la grafica del round (per ora: il tipo) | tipo |

Con «Ritmo Party TV» attivo alla creazione della stanza, le pause dipendono dalla quantità di testo, dai partecipanti e dai cambi in classifica. I tempi indicati esplicitamente nel formato hanno sempre la precedenza. Le stanze precedenti, i round d’asta e le stanze create con il ritmo adattivo disattivato usano ancora 8, 14 e 10 secondi. Il tempo per rispondere o votare resta invariato.

Il capo o la TV può premere «Avanti» per saltare le attese, salvo i turni attivi dell’asta.

## Tipi di round

- **`indovina`**: parola segreta dagli indizi del catalogo di Allusive; sulla TV si vede solo quanto ognuno è vicino.
  Campi: `secondi` (90), `indizi` quanti indizi mostrare (3), `indiziOgni` secondi tra un indizio e l'altro (0 = tutti subito),
  `maxTentativi` (60), `difficolta`, `punti: { "trovata": 100, "primo": 50, "fattore": 1 }` (chi non trova: miglior % × fattore).
- **`telepatia`**: un tema, ognuno scrive di nascosto una parola; punti = vicinanza media con gli altri.
  Campi: `secondi` (40), `temi` (lista propria, se no quella generale), `punti: { "uguale": 100, "fattore": 1 }`.
- **`impostore`**: tutti hanno la parola tranne uno; si scrive un'associazione, poi si vota; se l'impostore è preso può indovinare la parola.
  Serve almeno 3 giocatori. Campi: `secondi` (45), `secondiVoto` (30), `secondiUltima` (25), `difficolta` ("facile"),
  `punti: { "scoperto": 50, "franca": 150, "indovinata": 100 }`.
- **`scrivi_vota`**: uno spunto, risposte libere, voto anonimo alla migliore (non la propria).
  Campi: `secondi` (60), `secondiVoto` (30), `lunghezza` max caratteri (60), `spunti` (lista propria, se no quella generale;
  `{parola}` = parola a caso del catalogo), `punti: { "voto": 50 }` per ogni voto ricevuto.
- **`momento`**: senza punti (sfida, domanda, brindisi). `sceglie`: `"primo"`, `"ultimo"`, `"capo"`, `"casuale"` o niente
  (niente = la TV mostra un testo a caso). Campi: `testi` (lista propria) oppure `lista` (nome di una lista in `momenti`),
  `opzioni` quante scelte dare (3), `secondi` (25).

## Statistiche per i `titoli`

`migliorePct` (con `{parola}`), `trovate`, `tentativi`, `telepatia`, `fatteFranche`, `votiRicevuti`. Vince chi ha il valore più alto (sopra 0).
Nei testi: `{nome}`, `{valore}`, `{parola}`.

## Regole fisse

- Niente contenuti 18+ (After Dark è stato tolto). Sfide leggere, che tutti possono fare; il capo può spegnerle.
- Tipi di round nuovi (un mattone che non c'è) vanno chiesti: servono modifiche al motore, non solo al file.
- Testi per ora in italiano.

## Giochi da salotto

I sette giochi seguenti pescano dal proprio elenco `spunti`. Usare `{nome}` nelle scene per il protagonista.

- **chi_di_noi** richiede almeno tre giocatori. Ciascuno vota un’altra persona. Ogni voto ricevuto vale 25 punti.
- **processo** propone un’accusa. Il protagonista si difende a voce o per iscritto, poi la giuria vota per `secondiVoto` secondi.
- **non_ridere** propone una scena dal vivo. Il pubblico dichiara se ha riso. Come nel processo, 25 punti a chi vota e fino a 100 per chi si esibisce, in proporzione ai voti favorevoli.
- **mimo** e **disegno** usano parole concrete. Solo il protagonista riceve la soluzione. Nel disegno ogni tratto parte quando si solleva il dito.
- **intesa** usa domande personali leggere. Ognuno prova ad anticipare la risposta del protagonista.
- **storia** usa incipit. Il tempo in `secondi` vale per ciascun partecipante.

## Missioni e traditore

Il capo può disattivare le missioni prima di partire. La lista globale `missioni` deve contenere almeno dieci testi distinti. La conferma è personale e non assegna punti. Le carte si rivelano dopo il podio e restano accessibili dal riepilogo.

Per includere **traditore** inserire un solo round verso la fine con `opzione` uguale a `missioni` e `minGiocatori` uguale a 3. La carta speciale viene assegnata alla partenza. Ogni voto corretto vale 50 punti. Se il traditore vota e non è il solo più votato, ottiene 100 punti con almeno due voti validi.

## Maratone e tempi

Alle 22 serate del file, `eco/party_scalette.js` aggiunge tre maratone di circa 30, 60 e 90 minuti. Il motore sceglie i round per il gruppo e le opzioni, con un intervallo tra gli atti. Il tempo è una stima. I giocatori possono rispondere prima della scadenza. Le modifiche ai formati si verificano anche con `test/party_scalette.test.mjs`.

## Regia

L’interruttore `funzioni.party_palco` si applica alla creazione della sala. Il tabellone sblocca l’audio al primo gesto. Musica e voce si regolano separatamente. La musica proviene da dieci brani in `musica/` e scende sotto la voce di Mira. I nomi compaiono solo a schermo. L’audio preregistrato in italiano funziona senza richieste a ElevenLabs durante la partita.

Per ciascun evento del copione in `party/regia.js`, `party/palco/gesti.js` associa il testo parlato e due sequenze di pose del viso ai file `party/voci/<evento>1.mp3` e `<evento>2.mp3`. Sono due interpretazioni della stessa frase. Ogni fotogramma a 30 Hz contiene apertura, arrotondamento, sorriso e labiodentali. Se si cambia la registrazione vanno allineati anche il testo e le pose. Il copione testuale offre altre varianti quando la regia lascia spazio al tavolo.

Il modello locale `party/palco/mira.glb` usa Meshopt. In assenza di WebGL 2, con risparmio dati o movimento ridotto resta il ritratto WebP. Il telefono non carica il motore 3D. Il bundle è incluso nel ramo. Per rigenerarlo dai sorgenti con Three 0.180.0 ed esbuild 0.28.1 installati in una cartella separata, impostare DIR sulla cartella che contiene node_modules.

```sh
NODE_PATH="$DIR/node_modules" "$DIR/node_modules/.bin/esbuild" strumenti/web/mira/interprete.js --bundle --minify --outfile=party/palco/interprete.js
```

## Verifica e simulazione locale

Dalla radice del progetto, con Node aggiornato, eseguire i comandi seguenti.

```sh
node --import ./test/registra.mjs --test test/party*.test.mjs test/interruttori.test.mjs
node strumenti/web/mira/anteprima.mjs /tmp/serata-mira
python3 -m http.server 8080 --bind 127.0.0.1 --directory /tmp/serata-mira
```

Aprire `http://127.0.0.1:8080/`. Le tre partite registrano le viste di TV e giocatore prodotte dal motore con quattro ospiti fittizi. Enigmi e valori di affinità sono di prova. Il catalogo è consultabile anche per altri numeri di giocatori. La galleria Flutter è un extra facoltativo della sola anteprima privata, visibile se presente in `flutter/index.html`. Non si creano stanze reali.

Con `?tv=1&serata=spettacolo&scena=28` si entra in Solo TV alla presentazione del processo. Le altre serate disponibili sono `classica` e `asta`. La numerazione delle scene parte da 1. Se il browser lo consente, il pulsante schermo intero in Solo TV ingrandisce solo il tabellone e avvia la riproduzione. Invio o un tocco mettono in pausa e riprendono, le frecce cambiano scena ed Esc torna al lettore.

## L’asta delle parole

Nella sala TV seleziona **L’asta delle parole**. Si gioca in 4–10 con un telefono a testa. Per scegliere con chi giocare, entrate alternando Sole e Luna. In ogni squadra a turno un capitano offre e il compagno successivo fa da portavoce. Gli altri aiutano la squadra a decidere la risposta.

1. I due capitani aprono «Mostra la parola» sul proprio telefono al riparo dagli altri. La TV non riceve la soluzione.
2. Il primo capitano propone un numero di indizi. Il successivo deve scendere o passare. A uno si chiude subito. Lasciar scadere il tempo equivale a passare. Se entrambi passano prima di offrire, nessuno prende punti.
3. Chi vince scrive gli indizi tutti insieme, separati da spazi. Sono vietati numeri, punteggiatura, soluzione e relative forme. Il limite è l’offerta vincente.
4. Appena gli indizi compaiono sulla TV, il portavoce della stessa squadra ha una sola risposta. Se sbaglia o scade il tempo degli indizi o della risposta, vince l’altra squadra. Una vittoria vale 100 punti di squadra, qualunque sia il numero di componenti.
5. Il turno successivo cambia i ruoli. Vince il totale più alto dopo tre aste. In caso di parità si può fare la rivincita.

Il server ricorda incarichi, indizi, turno e scadenza. Riaprendo lo stesso link nello stesso browser si rientra con la propria identità. Durante l’asta il comando «Avanti» è sospeso per evitare salti accidentali.

Usare il tipo `asta` nella scaletta dedicata `asta` con `classifica: false`, così si tiene il punteggio di squadra. `massimo` imposta l’offerta iniziale consentita da 2 a 5, `secondiOfferta` il tempo per ogni rilancio (15), `secondi` il tempo per gli indizi (35), `secondiRisposta` quello per il portavoce (25). `punti.vittoria` imposta il premio. L’interruttore `funzioni.party_asta` regola le nuove sale.
