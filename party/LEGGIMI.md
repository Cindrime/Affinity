# Allusive Party: come si inventano le serate

Allusive Party è il gioco per le serate tra amici: la **TV** (o un PC) fa da tabellone su `cindrime.eu/party`,
gli amici giocano dal **telefono** col QR, dal browser, senza app né account.

**Per cambiare le serate si tocca SOLO `party/formati.json`.** Il motore (`eco/party_motore.js`),
il server (`eco/party.js`) e le pagine (`party/index.html`, `party/party.js`, `party/party.css`) non vanno toccati
per i contenuti. Dopo ogni modifica: `node --import ./test/registra.mjs --test test/party.test.mjs`
(controlla anche che il file sia valido: tipi esistenti, testi non vuoti, nessun campo sconosciuto importante).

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
| `tipo` | uno dei 5 mattoni qui sotto | (obbligatorio) |
| `titolo`, `testo` | cosa dice la TV quando presenta il round (accetta `{primo}`, `{ultimo}`, `{secondo}`, `{casuale}`, `{capo}`) | |
| `presentaSecondi` | quanto resta la presentazione (0 = niente presentazione) | 8 |
| `svelaSecondi`, `classificaSecondi` | durata dello svelamento e della classifica dopo il round | 14, 10 |
| `classifica` | `false` = niente classifica dopo questo round | true |
| `moltiplicatore` | punti del round × questo numero (es. 2 nel gran finale) | 1 |
| `minGiocatori` | il round si salta se ci sono meno giocatori | 0 |
| `opzione` | id di una voce di `opzioni`: se il capo la spegne il round si salta | |
| `aspetto` | nome di stile per la grafica del round (per ora: il tipo) | tipo |

Il capo (o la TV) può sempre premere «Avanti» per non aspettare il tempo.

## I 5 mattoni (tipi di round)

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
