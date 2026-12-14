# Interruttori del pannello admin (regola per Codex e per i thread)

**Regola:** ogni funzione nuova che si può accendere o spegnere deve avere il suo interruttore nel pannello admin,
in **Centro di controllo › Impostazioni › Interruttori**, con un nome in italiano, una riga che dice cosa fa
e il suo stato (acceso/spento). Niente interruttori solo nel codice, solo in una pagina web con token
o solo come chiave da scrivere a mano in «Aspetto › Regole».

## Come si aggiunge (5 minuti)

1. Aggiungi una voce in `eco/interruttori.js` (`INTERRUTTORI`), nella sezione giusta (`SEZIONI`):
   - `id` unico, `nome` breve in italiano, `cosa` = una frase su cosa succede ai giocatori;
   - `dove`: `"aspetto"` (regola letta dall'app con `AspettoRemoto.funzione('x')` o `regola<bool>('x', …)`),
     `"utenti"` o `"raccolta"` (configurazione in quel Durable Object: `chiave` + `campo`, `base` se serve),
     `"ambiente"` (variabile di Cloudflare, solo lettura);
   - `predefinito` = il valore quando nessuno l'ha mai toccato (deve essere lo stesso del codice che lo legge);
   - `delicato: true` se tocca soldi, monete, premi o tutti i giocatori insieme (il pannello chiede conferma);
   - `pannello`: nome della sezione admin con le impostazioni di dettaglio, se c'è.
2. Il codice della funzione legge lo stesso posto (stessa chiave, stesso campo). Il pannello scrive solo quel campo:
   il resto della configurazione non si tocca.
3. Funzione in una PR non ancora unita: metti `inArrivo: "PR 123"`. Il pannello la mostra spenta e bloccata.
   Chi unisce la PR toglie `inArrivo` e controlla `chiave`/`campo`.
4. `npm test`: `test/interruttori.test.mjs` fallisce se nell'app c'è un `AspettoRemoto.funzione()` o un
   `regola<bool>()` senza voce.

Le regole con un **numero** o un testo (orari, soglie, prezzi) restano in «Aspetto › Regole» o nel pannello
della loro sezione: gli Interruttori sono solo acceso/spento.

## Come funziona

- Server: `GET /api/gestione/interruttori` (solo admin) restituisce sezioni e voci con stato, predefinito,
  chi l'ha cambiato e quando; `POST {id, acceso}` cambia una voce e la scrive nel Registro azioni.
- App: `apps/gioco/lib/schermate/admin_interruttori.dart`: riepilogo (accese, spente, diverse dal predefinito),
  ricerca, filtri Tutti/Accesi/Spenti/Cambiati, sezioni, conferma per le voci delicate, lucchetto per le voci
  in arrivo o di Cloudflare, link «Altre impostazioni in …».

## Inventario al 13/12/2026 (prima di questa PR: dove stava)

### Modalità di gioco

| Interruttore | Cosa fa | Predefinito | Prima stava in |
|---|---|---|---|
| Detective | Carta «Detective»: i gialli di Surrexi. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.detective` |
| Avventura | Carta «Avventura»: mondi e costellazioni. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.avventura` |
| Categorie | Carta «Categorie» in «Altri modi di giocare». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.categorie` |
| Lampo | Carta «Lampo»: 90 secondi con serie e bonus. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.lampo` |
| Allenamento | Carta «Allenamento» sui punti deboli. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.allenamento` |
| Enigma della settimana | Carta dell'enigma creato da un giocatore. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.enigma_settimana` |
| Al contrario | Carta «Al contrario»: il giocatore dà gli indizi, Surrexi indovina. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.al_contrario` |
| Filo | Minigioco «Filo». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.filo` |
| Catena | Minigioco «Catena». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.catena` |
| Intruso | Minigioco «Intruso». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.intruso` |
| Ponte | Minigioco «Ponte». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.ponte` |
| Ordina | Minigioco «Ordina». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.ordina` |
| Svela | Minigioco «Svela». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.svela` |
| Mappa | Carta «Mappa» delle parole della community. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.mappa` |
| Raccolta | Carta «Raccolta»: stelle, temi e parole. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.raccolta` |
| Bacheca | Carta «Bacheca»: premi e traguardi. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.bacheca` |
| Diario di Surrexi | Carta «Diario di Surrexi». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.diario` |

### Nuovi giocatori e serie

| Interruttore | Cosa fa | Predefinito | Prima stava in |
|---|---|---|---|
| Prima partita guidata | Chi installa l'app gioca una prima partita facile e accompagnata. | acceso | Aspetto › Regole (regole pronte) |
| Consigli di Surrexi nella prima partita | Frasi brevi che spiegano cosa fare durante la prima partita. | acceso | Aspetto › Regole (regole pronte) |
| Salvaserie | Avviso nella Home e frase a fine Daily per non perdere la serie. | acceso | Aspetto › Regole (regole pronte) |
| Serie nel promemoria serale | La notifica della sera dice a che punto è la serie del giocatore. | acceso | Aspetto › Regole (regole pronte) |
| Coach personali (personaggi) | Nova, Atlas, Loki, Nyx ed Echo commentano il momento del giocatore a inizio e fine partita; scelta del coach nel Profilo e tono di Loki nelle Impostazioni. | acceso | nuovo (coach personali) |
| Premi di valore solo con email confermata _(in arrivo, PR 306)_ | Chi non ha confermato l'email non riceve i premi di valore. | spento | Giocatori e regali (PR 306) |

### Eventi e tornei

| Interruttore | Cosa fa | Predefinito | Prima stava in |
|---|---|---|---|
| Tornei per fuso orario | Chi gioca dalle Americhe vede le qualificazioni nelle fasce Est, Ovest e Sud invece che all'ora di Roma. | spento | pagina web /api/admin (token) |
| Calendario eventi | Mostra ai giocatori gli eventi programmati (ognuno va anche acceso nel calendario). | spento | pagina web /api/admin/eventi (token) |
| Badge automatici | Il server assegna da solo i badge (podi, tornei vinti, traguardi) quando si raggiungono. | spento | pagina web /api/admin/badge (token) |
| Sfida diretta dal link | Chi apre un link di sfida da ospite gioca subito l'enigma, senza l'introduzione. | spento | pagina web /api/admin/sfida-diretta (token) |
| Parola della settimana _(in arrivo, PR 321)_ | Calendario della parola della settimana. | spento | pagina web (PR 321) |

### Monete, guadagni e pubblicità

| Interruttore | Cosa fa | Predefinito | Prima stava in |
|---|---|---|---|
| Operazioni con monete | Guadagni e spese di monete registrati dal server. Spento = niente acquisti con monete, premi né regali. | spento | nessuna (solo rotta del server) |
| Importa file JSON (`import-json`) | Tasto «Importa file JSON» nelle sezioni Enigmi e Casi Detective del pannello: enigmi (6 lingue) o casi/traduzioni caricati da un file finiscono in «Da approvare», con resoconto di salvati e scartati (doppioni compresi). Spento = tasto nascosto e rotta rifiutata. | acceso | Contenuti e Surrexi |
| Traduzioni di Mira degli enigmi approvati (`traduzioni-enigmi`) | Mira traduce in en/es/pt/fr/de gli enigmi approvati solo in italiano (revisora madrelingua, giocatore di prova, soluzione nel vocabolario); le lingue che passano entrano subito, l'enigma resta approvato. Pagina admin web «Traduzioni degli enigmi» con «togli». Spento = niente elenco da tradurre e nessuna lingua nuova accettata (quelle già aggiunte restano). | acceso | Contenuti e Surrexi |
| Guadagni (interruttore generale) | Pubblicità e acquisti in euro. Spento = tutto nascosto nell'app e rifiutato dal server. | spento | Guadagni e pubblicità |
| Acquisti con soldi veri | Accetta gli acquisti dell'App Store. Funziona solo se anche «Guadagni» è acceso. | spento | nessuna (solo rotta del server) |
| Offerta «Togli pubblicità» | L'offerta si vede nel negozio (serve «Guadagni» acceso). | acceso | Guadagni e pubblicità |
| Video con premio | Interruttore di tutti i video scelti dal giocatore in cambio di un premio. | acceso | Guadagni e pubblicità |
| Video: indizio extra | Un indizio in più in partita guardando un video (mai nel Daily). | acceso | Guadagni e pubblicità |
| Video: scudo della serie | Uno scudo serie al giorno guardando un video. | acceso | Guadagni e pubblicità |
| Video: doppio premio Daily | Dopo il Daily vinto le monete raddoppiano con un video. | acceso | Guadagni e pubblicità |
| Video: giro della Ruota | Un giro in più della Ruota delle stelle al giorno con un video. | acceso | Guadagni e pubblicità |
| Annunci tra una partita e l'altra | Annunci a tutto schermo rari (regole di frequenza in «Guadagni e pubblicità»). | spento | Guadagni e pubblicità |
| Niente annuncio dopo un video | Se il giocatore ha appena visto un video con premio, il prossimo annuncio salta. | acceso | Guadagni e pubblicità |

### Contenuti e Surrexi

| Interruttore | Cosa fa | Predefinito | Prima stava in |
|---|---|---|---|
| Bozze automatiche delle espansioni | Quando ci sono abbastanza enigmi il server prepara una bozza di espansione. | spento | Espansioni |
| Espansioni nello Shop da sole | Gli album completi vanno nello Shop senza la tua pubblicazione (le avventure no). | acceso | Espansioni |
| Musica dal server | Chi ha acceso «Musica ambient» sente i brani scaricati dal server (quelli di Natale solo fino al 6/1). Spento = la musica di prima, dentro l'app. | acceso | nuovo (musica dal server, eco/musica.js) |
| Creazioni di Surrexi | Enigma infinito e «Fai scrivere un caso» del Detective, visibili solo se Mira li sa fare. | spento | Surrexi |
| Surrexi fuori servizio | Acceso = i giocatori vedono «Surrexi è fuori servizio» e i messaggi non si consumano. | spento | Surrexi |

### Avanzate

| Interruttore | Cosa fa | Predefinito | Prima stava in |
|---|---|---|---|
| Accetta acquisti di prova | Acquisti di prova (TestFlight, sandbox Apple). Da tenere spento quando l'app è sullo store. | spento | nessuna (solo rotta del server) |
| Saghe Detective in arrivo da sole | Gli episodi delle saghe entrano da soli tra i casi da approvare. Si cambia su Cloudflare (SAGHE_SPENTE). | acceso | Cloudflare |
| Pagine di condivisione | Pagine pubbliche per condividere risultati. Si cambia su Cloudflare (ALLUSIVE_CONDIVISIONE_ATTIVA = 1). | spento | Cloudflare |

Restano fuori (non sono acceso/spento o toccano le macchine): cervello dell'IA (Mira/Surrexi, in «Surrexi»),
modi della chat e di Plus (spenta/monete/soldi, in «Surrexi»), Pausa/Riprendi della produzione di enigmi e casi
sulla A100 (in «Enigmi» e «Casi Detective»), regole numeriche della pubblicità e delle serie.

### Grafica nuova (13/12/2026 sera, PR «Collegare tutta la grafica nuova rimasta fuori»)

| Interruttore | Cosa fa | Predefinito | Sezione |
|---|---|---|---|
| Skin delle feste e copertine dipinte (`funzioni.grafica_server`) | Il server carica una volta le 15 skin delle feste (Natale/Capodanno per tutti nei giorni della festa, Leggendaria nello Studio) e le copertine dipinte dei casi del Corvo e dei due misteri (`eco/grafica_server.js`, immagini in `contenuti/grafica/`). | acceso | Contenuti e Surrexi |
| Cornici delle feste (`funzioni.cornici_feste`) | Una partita durante una festa dà la cornice di quella festa per sempre (`servizi/cornici_speciali.dart`). | acceso | Nuovi giocatori e serie |
| Scene della pagina di benvenuto (`funzioni.benvenuto_scene`) | Lo sfondo della prima schermata passa tra benvenuto_1-3. | acceso | Nuovi giocatori e serie |
