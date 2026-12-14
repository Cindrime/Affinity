# CODA 2 — voci aggiuntive per Codex (dalla 143)

> Continua `CODA.md` (voci 001–142). Stesse regole, stesso metodo: `CODEX/fatte/NNN.md`, una PR in bozza per voce, `[no release] CODA NNN · titolo`, PR impilate, mai unire in main, nessun testo di gioco inventato. Per vedere questo file e le risposte di Claude in `IDEE.md`: `git fetch origin && git merge --no-edit origin/main` (se non è ancora in main: `origin/claude/project-thread-gt8xm2`) nel ramo su cui stai lavorando, poi continua. Le prime voci nascono dalle tue idee in `IDEE.md`, approvate.

### 143 · A · Home: «Riprendi» in primo piano se c'è una partita sospesa
- [ ] fatta (vale se esiste `CODEX/fatte/143.md`)

**Obiettivo:** Se esiste una partita sospesa, la carta «Riprendi» sta sopra ai suggerimenti. Il percorso del primo avvio (nessuna partita) resta identico.
**File da toccare:** `apps/gioco/lib/schermate/home.dart`
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 144 · A · Home: spiegare le quattro icone alla prima apertura
- [ ] fatta (vale se esiste `CODEX/fatte/144.md`)

**Obiettivo:** Un suggerimento (si mostra una sola volta, poi non torna) che indica nome e uso delle quattro icone della barra. Etichette dell'interfaccia con `tr()` nelle 6 lingue. NON aggiungere conteggi sulla barra se il dato non è già caricato dall'app.
**File da toccare:** `home.dart`, `lib/widget/barra_grafica.dart`, un test
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 145 · A · Aggiornamento obbligatorio: campo esplicito (server + app)
- [ ] fatta (vale se esiste `CODEX/fatte/145.md`)

**Obiettivo:** Aggiungere a `/api/versione-minima` il campo `obbligatoria` (bool, falso se assente): con `true` l'app non offre «Continua». Server con test e voce nel pannello; app: la schermata di aggiornamento rispetta il campo. Vecchie app: ignorano il campo, nessun blocco.
**File da toccare:** `eco/versione_minima.js`, `test/`, `apps/gioco/lib/schermate/aggiorna_app.dart`
**Come provarla:** `npm test` e `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** medio: mai bloccare per errore di rete; default NON obbligatoria
**Interruttore:** nessuno

### 146 · A · Letture del Daily: da 13 a massimo 3
- [ ] fatta (vale se esiste `CODEX/fatte/146.md`)

**Obiettivo:** Ottimizzare `GET /api/daily` per fare al massimo 3 letture (usare `eco/cache_pubblica.js` e leggere una chiave sola). Stessa risposta di prima (test dei contratti verde).
**File da toccare:** `worker.js` (gestore daily), `eco/cache_pubblica.js`, `test/`
**Come provarla:** `npm test`; il test di `docs/LETTURE_PUBBLICHE.md` deve passare
**Rischio:** medio: è la rotta più usata; nessun cambio di risposta
**Interruttore:** nessuno

### 147 · A · Letture della mappa: da 10 a massimo 3
- [ ] fatta (vale se esiste `CODEX/fatte/147.md`)

**Obiettivo:** Come sopra per `/api/mappa`.
**File da toccare:** `worker.js` (gestore mappa), `test/`
**Come provarla:** `npm test`
**Rischio:** medio
**Interruttore:** nessuno

### 148 · B · Home: «Solo Mode» dice dove porta
- [ ] fatta (vale se esiste `CODEX/fatte/148.md`)

**Obiettivo:** Il sottotitolo del tasto cambia fra «percorso iniziale» e «catalogo» in base ai dieci enigmi già fatti (stessa regola che usa oggi). Solo etichette dell'interfaccia.
**File da toccare:** `home.dart`
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 149 · B · Modalità: l'Archivio dice che il recupero vale per la serie
- [ ] fatta (vale se esiste `CODEX/fatte/149.md`)

**Obiettivo:** Indicare sulla voce Archivio, prima di entrare, che il recupero conta per la serie. Solo etichetta `tr()`.
**File da toccare:** `modalita_hub.dart` o `archivio_daily.dart`
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 150 · B · Detective: separare «riprendi» dai libri da iniziare
- [ ] fatta (vale se esiste `CODEX/fatte/150.md`)

**Obiettivo:** Nella libreria separare i casi in corso da quelli nuovi, mantenendo visibile il requisito degli episodi bloccati. Nessun testo nuovo di gioco.
**File da toccare:** `detective.dart`
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 151 · B · Eventi: mostrare la modalità già nella striscia
- [ ] fatta (vale se esiste `CODEX/fatte/151.md`)

**Obiettivo:** Nella striscia eventi indicare la modalità dell'evento (dal calendario del server), con titoli lunghi troncati bene.
**File da toccare:** `lib/widget/striscia_eventi.dart`
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 152 · B · Eventi: campo facoltativo «descrizione» (server)
- [ ] fatta (vale se esiste `CODEX/fatte/152.md`)

**Obiettivo:** Aggiungere al calendario eventi un campo `descrizione` facoltativo per lingua (it, en, es, fr, de, pt-BR) nel formato e nel pannello: solo la struttura e il test; i testi li scrive chi gestisce il gioco. L'app lo mostra nel dettaglio quando arriva.
**File da toccare:** `eco/eventi_5a.js`, `eco/eventi_5a.json` (solo struttura), `test/`
**Come provarla:** `npm test` (`--test-concurrency=3`)
**Rischio:** basso
**Interruttore:** nessuno

### 153 · B · Sfide: dire che la reazione è una sola per sfida
- [ ] fatta (vale se esiste `CODEX/fatte/153.md`)

**Obiettivo:** Prima del tocco, una breve indicazione che la reazione è unica e condivisa e che il primo invio chiude la scelta. Solo `tr()`.
**File da toccare:** `amici.dart`
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 154 · B · Lega: nomi delle divisioni riconosciuti dallo scanner
- [ ] fatta (vale se esiste `CODEX/fatte/154.md`)

**Obiettivo:** Fare in modo che `tool/lingue/controlla.py` riconosca il nome della divisione tradotto a runtime, come nel nuovo test, senza falsi «mancanti».
**File da toccare:** `tool/lingue/controlla.py`, un test
**Come provarla:** esegui lo script prima e dopo, allega i numeri nella PR
**Rischio:** basso
**Interruttore:** nessuno

### 155 · B · Qualificazioni: «ora locale» accanto al primo orario
- [ ] fatta (vale se esiste `CODEX/fatte/155.md`)

**Obiettivo:** Per chi gioca da un altro fuso, accanto all'orario della fascia scrivere che è l'ora locale del telefono (con il nome del fuso breve).
**File da toccare:** `tornei_online.dart`
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 156 · B · Classifica: Scheletro al posto dello spinner
- [ ] fatta (vale se esiste `CODEX/fatte/156.md`)

**Obiettivo:** Applicare il widget `Scheletro` alla Classifica (una sola schermata per PR).
**File da toccare:** `lib/schermate/online.dart`
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 157 · B · Anteprima di condivisione 1200×630 generata da codice
- [ ] fatta (vale se esiste `CODEX/fatte/157.md`)

**Obiettivo:** Generare con uno script (`tool/anteprima.py` o `.mjs`) l'immagine `anteprima-allusive.png` 1200×630 usando solo la «A» (`apps/gioco/assets/grafica/marchio/segno.svg`, invariata) su sfondo tinta unita dei colori del tema, senza testi inventati. Poi collegarla in `/e/` e `/daily/scheda/` (scheda grande). È la voce 042 sbloccata.
**File da toccare:** `tool/`, `eco/daily_scheda.js`, `worker.js` (solo l'URL immagine), `test/`
**Come provarla:** `npm test`; allega l'immagine nella PR
**Rischio:** basso
**Interruttore:** nessuno

### 158 · B · Letture delle altre rotte pubbliche sopra il limite
- [ ] fatta (vale se esiste `CODEX/fatte/158.md`)

**Obiettivo:** Le altre cinque rotte dell'elenco di `docs/LETTURE_PUBBLICHE.md` oltre 3 letture: una PR per rotta, stesso metodo.
**File da toccare:** `worker.js`, `docs/LETTURE_PUBBLICHE.md`
**Come provarla:** `npm test`
**Rischio:** medio
**Interruttore:** nessuno

### 159 · B · Test Flutter rotto già su main: avventura_stelle (4 stelle invece di 3)
- [ ] fatta (vale se esiste `CODEX/fatte/159.md`)

**Obiettivo:** Capire se è il test o l'app a essere sbagliato. Se è un vecchio riferimento visivo o un testo cambiato, aggiornare il test spiegando perché. Se è un difetto reale dell'app, correggerlo (cambio minimo) e dirlo nella PR. Non saltare e non disabilitare il test.
**File da toccare:** `apps/gioco/test/avventura_stelle*` e il file dell'app interessato
**Come provarla:** `cd apps/gioco && flutter test <il file>`
**Rischio:** medio: potrebbe essere un difetto vero
**Interruttore:** nessuno

### 160 · B · Test Flutter rotto già su main: accessibilita (Profilo)
- [ ] fatta (vale se esiste `CODEX/fatte/160.md`)

**Obiettivo:** Capire se è il test o l'app a essere sbagliato. Se è un vecchio riferimento visivo o un testo cambiato, aggiornare il test spiegando perché. Se è un difetto reale dell'app, correggerlo (cambio minimo) e dirlo nella PR. Non saltare e non disabilitare il test.
**File da toccare:** `apps/gioco/test/accessibilita_test.dart` e il file dell'app interessato
**Come provarla:** `cd apps/gioco && flutter test <il file>`
**Rischio:** medio: potrebbe essere un difetto vero
**Interruttore:** nessuno

### 161 · B · Test Flutter rotto già su main: foto (intro)
- [ ] fatta (vale se esiste `CODEX/fatte/161.md`)

**Obiettivo:** Capire se è il test o l'app a essere sbagliato. Se è un vecchio riferimento visivo o un testo cambiato, aggiornare il test spiegando perché. Se è un difetto reale dell'app, correggerlo (cambio minimo) e dirlo nella PR. Non saltare e non disabilitare il test.
**File da toccare:** `apps/gioco/test/foto*` e il file dell'app interessato
**Come provarla:** `cd apps/gioco && flutter test <il file>`
**Rischio:** medio: potrebbe essere un difetto vero
**Interruttore:** nessuno

### 162 · B · Test Flutter rotto già su main: lingue_partita (intro in 5 lingue)
- [ ] fatta (vale se esiste `CODEX/fatte/162.md`)

**Obiettivo:** Capire se è il test o l'app a essere sbagliato. Se è un vecchio riferimento visivo o un testo cambiato, aggiornare il test spiegando perché. Se è un difetto reale dell'app, correggerlo (cambio minimo) e dirlo nella PR. Non saltare e non disabilitare il test.
**File da toccare:** `apps/gioco/test/lingue_partita*` e il file dell'app interessato
**Come provarla:** `cd apps/gioco && flutter test <il file>`
**Rischio:** medio: potrebbe essere un difetto vero
**Interruttore:** nessuno

### 163 · B · Test Flutter rotto già su main: admin_revisione (testo atteso)
- [ ] fatta (vale se esiste `CODEX/fatte/163.md`)

**Obiettivo:** Capire se è il test o l'app a essere sbagliato. Se è un vecchio riferimento visivo o un testo cambiato, aggiornare il test spiegando perché. Se è un difetto reale dell'app, correggerlo (cambio minimo) e dirlo nella PR. Non saltare e non disabilitare il test.
**File da toccare:** `apps/gioco/test/admin_revisione_test.dart` e il file dell'app interessato
**Come provarla:** `cd apps/gioco && flutter test <il file>`
**Rischio:** medio: potrebbe essere un difetto vero
**Interruttore:** nessuno

### 164 · B · Test Flutter rotto già su main: tema_festa (medaglione)
- [ ] fatta (vale se esiste `CODEX/fatte/164.md`)

**Obiettivo:** Capire se è il test o l'app a essere sbagliato. Se è un vecchio riferimento visivo o un testo cambiato, aggiornare il test spiegando perché. Se è un difetto reale dell'app, correggerlo (cambio minimo) e dirlo nella PR. Non saltare e non disabilitare il test.
**File da toccare:** `apps/gioco/test/tema_festa*` e il file dell'app interessato
**Come provarla:** `cd apps/gioco && flutter test <il file>`
**Rischio:** medio: potrebbe essere un difetto vero
**Interruttore:** nessuno

### 165 · B · Test di flusso: Primo avvio come ospite fino al primo Daily
- [ ] fatta (vale se esiste `CODEX/fatte/165.md`)

**Obiettivo:** Un test di integrazione/widget con server finto del percorso: intro → benvenuto → Daily → fine partita. Deve fallire se un tasto del percorso sparisce o porta altrove.
**File da toccare:** `apps/gioco/test/flusso_<nome>_test.dart` (file nuovo)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 166 · B · Test di flusso: Registrazione e accesso
- [ ] fatta (vale se esiste `CODEX/fatte/166.md`)

**Obiettivo:** Un test di integrazione/widget con server finto del percorso: creare account, uscire, rientrare, recupero password (con server finto). Deve fallire se un tasto del percorso sparisce o porta altrove.
**File da toccare:** `apps/gioco/test/flusso_<nome>_test.dart` (file nuovo)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 167 · B · Test di flusso: Acquisto di un oggetto con le monete
- [ ] fatta (vale se esiste `CODEX/fatte/167.md`)

**Obiettivo:** Un test di integrazione/widget con server finto del percorso: negozio → conferma → saldo aggiornato → equipaggiare. Deve fallire se un tasto del percorso sparisce o porta altrove.
**File da toccare:** `apps/gioco/test/flusso_<nome>_test.dart` (file nuovo)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 168 · B · Test di flusso: Sfida a un amico
- [ ] fatta (vale se esiste `CODEX/fatte/168.md`)

**Obiettivo:** Un test di integrazione/widget con server finto del percorso: creare, ricevere, giocare, esito, reazione. Deve fallire se un tasto del percorso sparisce o porta altrove.
**File da toccare:** `apps/gioco/test/flusso_<nome>_test.dart` (file nuovo)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 169 · B · Test di flusso: Torneo: iscrizione e fascia
- [ ] fatta (vale se esiste `CODEX/fatte/169.md`)

**Obiettivo:** Un test di integrazione/widget con server finto del percorso: preventivo, iscrizione, stato fascia, orario locale. Deve fallire se un tasto del percorso sparisce o porta altrove.
**File da toccare:** `apps/gioco/test/flusso_<nome>_test.dart` (file nuovo)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 170 · B · Test di flusso: Detective: aprire e finire un caso
- [ ] fatta (vale se esiste `CODEX/fatte/170.md`)

**Obiettivo:** Un test di integrazione/widget con server finto del percorso: libreria → caso → indizi → soluzione. Deve fallire se un tasto del percorso sparisce o porta altrove.
**File da toccare:** `apps/gioco/test/flusso_<nome>_test.dart` (file nuovo)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 171 · B · Test di flusso: Posta: ricevere e ritirare un premio
- [ ] fatta (vale se esiste `CODEX/fatte/171.md`)

**Obiettivo:** Un test di integrazione/widget con server finto del percorso: lista → apri → ritira → saldo. Deve fallire se un tasto del percorso sparisce o porta altrove.
**File da toccare:** `apps/gioco/test/flusso_<nome>_test.dart` (file nuovo)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 172 · B · Test di flusso: Impostazioni: lingua e notifiche
- [ ] fatta (vale se esiste `CODEX/fatte/172.md`)

**Obiettivo:** Un test di integrazione/widget con server finto del percorso: cambio lingua in tempo reale, preferenze notifiche. Deve fallire se un tasto del percorso sparisce o porta altrove.
**File da toccare:** `apps/gioco/test/flusso_<nome>_test.dart` (file nuovo)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 173 · B · Test di flusso: Link di sfida e deep link
- [ ] fatta (vale se esiste `CODEX/fatte/173.md`)

**Obiettivo:** Un test di integrazione/widget con server finto del percorso: /e/…, /a/…, affinity://… con app chiusa e aperta. Deve fallire se un tasto del percorso sparisce o porta altrove.
**File da toccare:** `apps/gioco/test/flusso_<nome>_test.dart` (file nuovo)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 174 · B · Test di flusso: Offline e ritorno della rete
- [ ] fatta (vale se esiste `CODEX/fatte/174.md`)

**Obiettivo:** Un test di integrazione/widget con server finto del percorso: giocare senza rete, ritorno, riprova automatica. Deve fallire se un tasto del percorso sparisce o porta altrove.
**File da toccare:** `apps/gioco/test/flusso_<nome>_test.dart` (file nuovo)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 175 · B · Dettaglio trasversale: Etichette dei tasti solo-icona in tutta l'app (elenco e correzione)
- [ ] fatta (vale se esiste `CODEX/fatte/175.md`)

**Obiettivo:** Etichette dei tasti solo-icona in tutta l'app (elenco e correzione). Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 176 · B · Dettaglio trasversale: Ordine del focus con tastiera esterna/VoiceOver nelle schermate principali
- [ ] fatta (vale se esiste `CODEX/fatte/176.md`)

**Obiettivo:** Ordine del focus con tastiera esterna/VoiceOver nelle schermate principali. Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 177 · B · Dettaglio trasversale: Scorrimento e rimbalzo coerenti (iOS/Android) nelle liste
- [ ] fatta (vale se esiste `CODEX/fatte/177.md`)

**Obiettivo:** Scorrimento e rimbalzo coerenti (iOS/Android) nelle liste. Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 178 · B · Dettaglio trasversale: Messaggi d'errore: un solo stile, mai tecnici
- [ ] fatta (vale se esiste `CODEX/fatte/178.md`)

**Obiettivo:** Messaggi d'errore: un solo stile, mai tecnici. Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 179 · B · Dettaglio trasversale: Conferme di azioni distruttive: stessa forma ovunque
- [ ] fatta (vale se esiste `CODEX/fatte/179.md`)

**Obiettivo:** Conferme di azioni distruttive: stessa forma ovunque. Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 180 · B · Dettaglio trasversale: Date e numeri nel formato della lingua scelta (data, ora, migliaia)
- [ ] fatta (vale se esiste `CODEX/fatte/180.md`)

**Obiettivo:** Date e numeri nel formato della lingua scelta (data, ora, migliaia). Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 181 · B · Dettaglio trasversale: Plurali corretti nelle 6 lingue (1 giorno / 2 giorni…)
- [ ] fatta (vale se esiste `CODEX/fatte/181.md`)

**Obiettivo:** Plurali corretti nelle 6 lingue (1 giorno / 2 giorni…). Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 182 · B · Dettaglio trasversale: Maiuscole e punteggiatura uniformi nei titoli
- [ ] fatta (vale se esiste `CODEX/fatte/182.md`)

**Obiettivo:** Maiuscole e punteggiatura uniformi nei titoli. Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 183 · B · Dettaglio trasversale: Tema scuro/chiaro: ogni schermata leggibile in entrambi
- [ ] fatta (vale se esiste `CODEX/fatte/183.md`)

**Obiettivo:** Tema scuro/chiaro: ogni schermata leggibile in entrambi. Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 184 · B · Dettaglio trasversale: Rotazione schermo: nessun crash o taglio
- [ ] fatta (vale se esiste `CODEX/fatte/184.md`)

**Obiettivo:** Rotazione schermo: nessun crash o taglio. Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 185 · B · Dettaglio trasversale: Schermate piccole: iPhone SE e Android 360×640
- [ ] fatta (vale se esiste `CODEX/fatte/185.md`)

**Obiettivo:** Schermate piccole: iPhone SE e Android 360×640. Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 186 · B · Dettaglio trasversale: iPad e tablet: larghezza massima del contenuto
- [ ] fatta (vale se esiste `CODEX/fatte/186.md`)

**Obiettivo:** iPad e tablet: larghezza massima del contenuto. Elenco dei casi trovati nella PR e correzioni (max 5 file per PR; se sono di più, altra PR).
**File da toccare:** le schermate interessate
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 187 · C · TODO nei test del server: ordine_ter e parita_bis
- [ ] fatta (vale se esiste `CODEX/fatte/187.md`)

**Obiettivo:** Capire cosa sono i due TODO, risolverli se banali o descriverli in una riga in `CODEX/IDEE.md`.
**File da toccare:** `test/`
**Come provarla:** `npm test`
**Rischio:** basso
**Interruttore:** nessuno

### 188 · C · Giocatore nuovo: chiarezza di home
- [ ] fatta (vale se esiste `CODEX/fatte/188.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/home.dart` (+ test `apps/gioco/test/nuovo_home_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 189 · C · Giocatore nuovo: chiarezza di partita
- [ ] fatta (vale se esiste `CODEX/fatte/189.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/partita.dart` (+ test `apps/gioco/test/nuovo_partita_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 190 · C · Giocatore nuovo: chiarezza di fine
- [ ] fatta (vale se esiste `CODEX/fatte/190.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/fine.dart` (+ test `apps/gioco/test/nuovo_fine_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 191 · C · Giocatore nuovo: chiarezza di modalita_hub
- [ ] fatta (vale se esiste `CODEX/fatte/191.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/modalita_hub.dart` (+ test `apps/gioco/test/nuovo_modalita_hub_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 192 · C · Giocatore nuovo: chiarezza di modalita
- [ ] fatta (vale se esiste `CODEX/fatte/192.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/modalita.dart` (+ test `apps/gioco/test/nuovo_modalita_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 193 · C · Giocatore nuovo: chiarezza di tornei_online
- [ ] fatta (vale se esiste `CODEX/fatte/193.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/tornei_online.dart` (+ test `apps/gioco/test/nuovo_tornei_online_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 194 · C · Giocatore nuovo: chiarezza di profilo
- [ ] fatta (vale se esiste `CODEX/fatte/194.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/profilo.dart` (+ test `apps/gioco/test/nuovo_profilo_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 195 · C · Giocatore nuovo: chiarezza di negozio
- [ ] fatta (vale se esiste `CODEX/fatte/195.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/negozio.dart` (+ test `apps/gioco/test/nuovo_negozio_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 196 · C · Giocatore nuovo: chiarezza di bacheca
- [ ] fatta (vale se esiste `CODEX/fatte/196.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/bacheca.dart` (+ test `apps/gioco/test/nuovo_bacheca_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 197 · C · Giocatore nuovo: chiarezza di amici
- [ ] fatta (vale se esiste `CODEX/fatte/197.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/amici.dart` (+ test `apps/gioco/test/nuovo_amici_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 198 · C · Giocatore nuovo: chiarezza di club
- [ ] fatta (vale se esiste `CODEX/fatte/198.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/club.dart` (+ test `apps/gioco/test/nuovo_club_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 199 · C · Giocatore nuovo: chiarezza di lega
- [ ] fatta (vale se esiste `CODEX/fatte/199.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/lega.dart` (+ test `apps/gioco/test/nuovo_lega_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 200 · C · Giocatore nuovo: chiarezza di stagione
- [ ] fatta (vale se esiste `CODEX/fatte/200.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/stagione.dart` (+ test `apps/gioco/test/nuovo_stagione_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 201 · C · Giocatore nuovo: chiarezza di posta
- [ ] fatta (vale se esiste `CODEX/fatte/201.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/posta.dart` (+ test `apps/gioco/test/nuovo_posta_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 202 · C · Giocatore nuovo: chiarezza di impostazioni
- [ ] fatta (vale se esiste `CODEX/fatte/202.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/impostazioni.dart` (+ test `apps/gioco/test/nuovo_impostazioni_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 203 · C · Giocatore nuovo: chiarezza di detective
- [ ] fatta (vale se esiste `CODEX/fatte/203.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/detective.dart` (+ test `apps/gioco/test/nuovo_detective_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 204 · C · Giocatore nuovo: chiarezza di diario
- [ ] fatta (vale se esiste `CODEX/fatte/204.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/diario.dart` (+ test `apps/gioco/test/nuovo_diario_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 205 · C · Giocatore nuovo: chiarezza di storie
- [ ] fatta (vale se esiste `CODEX/fatte/205.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/storie.dart` (+ test `apps/gioco/test/nuovo_storie_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 206 · C · Giocatore nuovo: chiarezza di avventura
- [ ] fatta (vale se esiste `CODEX/fatte/206.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/avventura.dart` (+ test `apps/gioco/test/nuovo_avventura_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 207 · C · Giocatore nuovo: chiarezza di espansioni
- [ ] fatta (vale se esiste `CODEX/fatte/207.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/espansioni.dart` (+ test `apps/gioco/test/nuovo_espansioni_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 208 · C · Giocatore nuovo: chiarezza di archivio_daily
- [ ] fatta (vale se esiste `CODEX/fatte/208.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/archivio_daily.dart` (+ test `apps/gioco/test/nuovo_archivio_daily_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 209 · C · Giocatore nuovo: chiarezza di allenamento
- [ ] fatta (vale se esiste `CODEX/fatte/209.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/allenamento.dart` (+ test `apps/gioco/test/nuovo_allenamento_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 210 · C · Giocatore nuovo: chiarezza di categorie
- [ ] fatta (vale se esiste `CODEX/fatte/210.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/categorie.dart` (+ test `apps/gioco/test/nuovo_categorie_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 211 · C · Giocatore nuovo: chiarezza di competizioni_hub
- [ ] fatta (vale se esiste `CODEX/fatte/211.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/competizioni_hub.dart` (+ test `apps/gioco/test/nuovo_competizioni_hub_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 212 · C · Giocatore nuovo: chiarezza di costellazione_personale
- [ ] fatta (vale se esiste `CODEX/fatte/212.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/costellazione_personale.dart` (+ test `apps/gioco/test/nuovo_costellazione_personale_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 213 · C · Giocatore nuovo: chiarezza di filo
- [ ] fatta (vale se esiste `CODEX/fatte/213.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/filo.dart` (+ test `apps/gioco/test/nuovo_filo_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 214 · C · Giocatore nuovo: chiarezza di infinito
- [ ] fatta (vale se esiste `CODEX/fatte/214.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/infinito.dart` (+ test `apps/gioco/test/nuovo_infinito_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 215 · C · Giocatore nuovo: chiarezza di mappa
- [ ] fatta (vale se esiste `CODEX/fatte/215.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/mappa.dart` (+ test `apps/gioco/test/nuovo_mappa_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 216 · C · Giocatore nuovo: chiarezza di minigiochi
- [ ] fatta (vale se esiste `CODEX/fatte/216.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/minigiochi.dart` (+ test `apps/gioco/test/nuovo_minigiochi_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 217 · C · Giocatore nuovo: chiarezza di online
- [ ] fatta (vale se esiste `CODEX/fatte/217.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/online.dart` (+ test `apps/gioco/test/nuovo_online_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 218 · C · Giocatore nuovo: chiarezza di party_hub
- [ ] fatta (vale se esiste `CODEX/fatte/218.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/party_hub.dart` (+ test `apps/gioco/test/nuovo_party_hub_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 219 · C · Giocatore nuovo: chiarezza di prova
- [ ] fatta (vale se esiste `CODEX/fatte/219.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/prova.dart` (+ test `apps/gioco/test/nuovo_prova_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 220 · C · Giocatore nuovo: chiarezza di raccolta
- [ ] fatta (vale se esiste `CODEX/fatte/220.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/raccolta.dart` (+ test `apps/gioco/test/nuovo_raccolta_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 221 · C · Giocatore nuovo: chiarezza di rivali
- [ ] fatta (vale se esiste `CODEX/fatte/221.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/rivali.dart` (+ test `apps/gioco/test/nuovo_rivali_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 222 · C · Giocatore nuovo: chiarezza di ruota
- [ ] fatta (vale se esiste `CODEX/fatte/222.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/ruota.dart` (+ test `apps/gioco/test/nuovo_ruota_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 223 · C · Giocatore nuovo: chiarezza di sociale
- [ ] fatta (vale se esiste `CODEX/fatte/223.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/sociale.dart` (+ test `apps/gioco/test/nuovo_sociale_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 224 · C · Giocatore nuovo: chiarezza di stanze
- [ ] fatta (vale se esiste `CODEX/fatte/224.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/stanze.dart` (+ test `apps/gioco/test/nuovo_stanze_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 225 · C · Giocatore nuovo: chiarezza di tutorial
- [ ] fatta (vale se esiste `CODEX/fatte/225.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/tutorial.dart` (+ test `apps/gioco/test/nuovo_tutorial_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 226 · C · Giocatore nuovo: chiarezza di benvenuto
- [ ] fatta (vale se esiste `CODEX/fatte/226.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/benvenuto.dart` (+ test `apps/gioco/test/nuovo_benvenuto_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 227 · C · Giocatore nuovo: chiarezza di intro
- [ ] fatta (vale se esiste `CODEX/fatte/227.md`)

**Obiettivo:** Leggi la schermata come chi apre Allusive per la prima volta: cosa non è chiaro? Correggi ciò che si risolve con etichette, ordine, evidenziazione o stati vuoti (solo `tr()` e interfaccia, nessun testo di gioco nuovo). Tutto il resto, scrivilo in `CODEX/IDEE.md` con file e proposta.
**File da toccare:** `apps/gioco/lib/schermate/intro.dart` (+ test `apps/gioco/test/nuovo_intro_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 228 · C · Scheda documento: home
- [ ] fatta (vale se esiste `CODEX/fatte/228.md`)

**Obiettivo:** Scrivi `docs/schermate/home.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/home.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 229 · C · Scheda documento: partita
- [ ] fatta (vale se esiste `CODEX/fatte/229.md`)

**Obiettivo:** Scrivi `docs/schermate/partita.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/partita.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 230 · C · Scheda documento: fine
- [ ] fatta (vale se esiste `CODEX/fatte/230.md`)

**Obiettivo:** Scrivi `docs/schermate/fine.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/fine.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 231 · C · Scheda documento: modalita
- [ ] fatta (vale se esiste `CODEX/fatte/231.md`)

**Obiettivo:** Scrivi `docs/schermate/modalita.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/modalita.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 232 · C · Scheda documento: tornei_online
- [ ] fatta (vale se esiste `CODEX/fatte/232.md`)

**Obiettivo:** Scrivi `docs/schermate/tornei_online.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/tornei_online.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 233 · C · Scheda documento: profilo
- [ ] fatta (vale se esiste `CODEX/fatte/233.md`)

**Obiettivo:** Scrivi `docs/schermate/profilo.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/profilo.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 234 · C · Scheda documento: negozio
- [ ] fatta (vale se esiste `CODEX/fatte/234.md`)

**Obiettivo:** Scrivi `docs/schermate/negozio.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/negozio.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 235 · C · Scheda documento: bacheca
- [ ] fatta (vale se esiste `CODEX/fatte/235.md`)

**Obiettivo:** Scrivi `docs/schermate/bacheca.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/bacheca.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 236 · C · Scheda documento: amici
- [ ] fatta (vale se esiste `CODEX/fatte/236.md`)

**Obiettivo:** Scrivi `docs/schermate/amici.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/amici.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 237 · C · Scheda documento: club
- [ ] fatta (vale se esiste `CODEX/fatte/237.md`)

**Obiettivo:** Scrivi `docs/schermate/club.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/club.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 238 · C · Scheda documento: lega
- [ ] fatta (vale se esiste `CODEX/fatte/238.md`)

**Obiettivo:** Scrivi `docs/schermate/lega.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/lega.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 239 · C · Scheda documento: stagione
- [ ] fatta (vale se esiste `CODEX/fatte/239.md`)

**Obiettivo:** Scrivi `docs/schermate/stagione.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/stagione.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 240 · C · Scheda documento: posta
- [ ] fatta (vale se esiste `CODEX/fatte/240.md`)

**Obiettivo:** Scrivi `docs/schermate/posta.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/posta.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 241 · C · Scheda documento: impostazioni
- [ ] fatta (vale se esiste `CODEX/fatte/241.md`)

**Obiettivo:** Scrivi `docs/schermate/impostazioni.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/impostazioni.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 242 · C · Scheda documento: detective
- [ ] fatta (vale se esiste `CODEX/fatte/242.md`)

**Obiettivo:** Scrivi `docs/schermate/detective.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/detective.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 243 · C · Scheda documento: diario
- [ ] fatta (vale se esiste `CODEX/fatte/243.md`)

**Obiettivo:** Scrivi `docs/schermate/diario.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/diario.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 244 · C · Scheda documento: avventura
- [ ] fatta (vale se esiste `CODEX/fatte/244.md`)

**Obiettivo:** Scrivi `docs/schermate/avventura.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/avventura.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 245 · C · Scheda documento: espansioni
- [ ] fatta (vale se esiste `CODEX/fatte/245.md`)

**Obiettivo:** Scrivi `docs/schermate/espansioni.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/espansioni.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 246 · C · Scheda documento: archivio_daily
- [ ] fatta (vale se esiste `CODEX/fatte/246.md`)

**Obiettivo:** Scrivi `docs/schermate/archivio_daily.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/archivio_daily.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 247 · C · Scheda documento: allenamento
- [ ] fatta (vale se esiste `CODEX/fatte/247.md`)

**Obiettivo:** Scrivi `docs/schermate/allenamento.md` (max 1 pagina, frasi semplici, per Andrei che non è programmatore): a cosa serve la schermata, cosa vede il giocatore nei vari stati, quali rotte del server usa, quali interruttori la governano, cosa si può migliorare. Solo lettura del codice: nessuna modifica all'app.
**File da toccare:** `docs/schermate/allenamento.md` (file nuovo)
**Come provarla:** rileggi che i nomi di rotte e interruttori esistano davvero (`grep`)
**Rischio:** basso
**Interruttore:** nessuno

### 248 · C · Prestazioni: Home: ricostruzioni inutili (`RepaintBoundary`, `const`)
- [ ] fatta (vale se esiste `CODEX/fatte/248.md`)

**Obiettivo:** Home: ricostruzioni inutili (`RepaintBoundary`, `const`). Misura prima/dopo con numeri nella PR (anche approssimati con test di widget); nessun cambio di aspetto o di regole.
**File da toccare:** i file della schermata interessata (max 3 per PR)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** medio
**Interruttore:** nessuno

### 249 · C · Prestazioni: Partita: tastiera e animazioni a 60 fps
- [ ] fatta (vale se esiste `CODEX/fatte/249.md`)

**Obiettivo:** Partita: tastiera e animazioni a 60 fps. Misura prima/dopo con numeri nella PR (anche approssimati con test di widget); nessun cambio di aspetto o di regole.
**File da toccare:** i file della schermata interessata (max 3 per PR)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** medio
**Interruttore:** nessuno

### 250 · C · Prestazioni: Negozio: immagini con `cacheWidth` e caricamento a richiesta
- [ ] fatta (vale se esiste `CODEX/fatte/250.md`)

**Obiettivo:** Negozio: immagini con `cacheWidth` e caricamento a richiesta. Misura prima/dopo con numeri nella PR (anche approssimati con test di widget); nessun cambio di aspetto o di regole.
**File da toccare:** i file della schermata interessata (max 3 per PR)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** medio
**Interruttore:** nessuno

### 251 · C · Prestazioni: Classifica e Amici: liste lunghe
- [ ] fatta (vale se esiste `CODEX/fatte/251.md`)

**Obiettivo:** Classifica e Amici: liste lunghe. Misura prima/dopo con numeri nella PR (anche approssimati con test di widget); nessun cambio di aspetto o di regole.
**File da toccare:** i file della schermata interessata (max 3 per PR)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** medio
**Interruttore:** nessuno

### 252 · C · Prestazioni: Avvio a freddo: cosa rimandare dopo il primo frame
- [ ] fatta (vale se esiste `CODEX/fatte/252.md`)

**Obiettivo:** Avvio a freddo: cosa rimandare dopo il primo frame. Misura prima/dopo con numeri nella PR (anche approssimati con test di widget); nessun cambio di aspetto o di regole.
**File da toccare:** i file della schermata interessata (max 3 per PR)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** medio
**Interruttore:** nessuno

### 253 · C · Prestazioni: Memoria: immagini grandi liberate quando si esce dalla schermata
- [ ] fatta (vale se esiste `CODEX/fatte/253.md`)

**Obiettivo:** Memoria: immagini grandi liberate quando si esce dalla schermata. Misura prima/dopo con numeri nella PR (anche approssimati con test di widget); nessun cambio di aspetto o di regole.
**File da toccare:** i file della schermata interessata (max 3 per PR)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** medio
**Interruttore:** nessuno

### 254 · C · Prestazioni: Batteria: animazioni ferme in background e con risparmio energetico
- [ ] fatta (vale se esiste `CODEX/fatte/254.md`)

**Obiettivo:** Batteria: animazioni ferme in background e con risparmio energetico. Misura prima/dopo con numeri nella PR (anche approssimati con test di widget); nessun cambio di aspetto o di regole.
**File da toccare:** i file della schermata interessata (max 3 per PR)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** medio
**Interruttore:** nessuno

### 255 · C · Prestazioni: Dimensione dell'app: asset non usati (elenco, non cancellare)
- [ ] fatta (vale se esiste `CODEX/fatte/255.md`)

**Obiettivo:** Dimensione dell'app: asset non usati (elenco, non cancellare). Misura prima/dopo con numeri nella PR (anche approssimati con test di widget); nessun cambio di aspetto o di regole.
**File da toccare:** i file della schermata interessata (max 3 per PR)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** medio
**Interruttore:** nessuno

### 256 · C · Prestazioni: Rete: richieste duplicate allo stesso avvio
- [ ] fatta (vale se esiste `CODEX/fatte/256.md`)

**Obiettivo:** Rete: richieste duplicate allo stesso avvio. Misura prima/dopo con numeri nella PR (anche approssimati con test di widget); nessun cambio di aspetto o di regole.
**File da toccare:** i file della schermata interessata (max 3 per PR)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** medio
**Interruttore:** nessuno

### 257 · C · Prestazioni: Cache locale: dati del server riusati per pochi minuti
- [ ] fatta (vale se esiste `CODEX/fatte/257.md`)

**Obiettivo:** Cache locale: dati del server riusati per pochi minuti. Misura prima/dopo con numeri nella PR (anche approssimati con test di widget); nessun cambio di aspetto o di regole.
**File da toccare:** i file della schermata interessata (max 3 per PR)
**Come provarla:** `cd apps/gioco && flutter test <file di test della voce> && flutter analyze` senza nuovi avvisi
**Rischio:** medio
**Interruttore:** nessuno
