# CODA LAVORI PER CODEX — Allusive (142 voci)

> File scritto da Claude per Codex. Si comunica **solo tramite questo repository**. Voci piccole, indipendenti, ~10 minuti ciascuna. Ordine = valore decrescente (A → B → C).

## Come lavorare (leggi tutto, poi non fermarti mai)
1. **Prendi la prima voce NON fatta**: una voce è fatta se esiste `CODEX/fatte/<NNN>.md`. Per saperlo in un colpo: `node CODEX/stato.mjs` (stampa la prossima voce e quante ne restano).
2. Una voce = **una PR in bozza** (draft) con titolo `[no release] CODA NNN · <titolo della voce>`. Ramo `codex-c/NNN`. **Parti dal ramo della voce precedente** (PR impilate: la prima voce parte da `main`), così vedi i file `CODEX/fatte/` già creati e non rifai niente.
3. Nella PR aggiungi **solo** `CODEX/fatte/NNN.md` (3–5 righe: cosa hai fatto, come l'hai provato, rischi) oltre ai file della voce. **Non modificare questo file** (evita conflitti): lo aggiorna chi coordina.
4. **Finita una voce, prendi subito la prossima.** Mai fermarti ad aspettare una risposta: se ti serve una decisione, scrivila in `CODEX/IDEE.md` (sezione «Domande») e vai alla voce dopo.
5. Hai un'idea o hai trovato un problema? Scrivilo in `CODEX/IDEE.md`. Chi coordina risponde lì sotto; puoi anche chiedere il tuo parere.

## Regole fisse (valgono sempre)
- **Mai unire in `main`.** Solo PR in bozza; unisce chi coordina. Non toccare le PR altrui né i rami `claude/…`.
- **Un file per voce**: non toccare file di altre voci (evita conflitti). File condivisi (`eco/interruttori.js`, cataloghi lingua, `worker.js`): solo la riga necessaria.
- **Nessun testo di gioco inventato da te** (frasi, enigmi, premi, descrizioni): i contenuti vengono dal server o da chi gestisce il gioco. Tu fai interfaccia, collegamenti, test, grafica con immagini già presenti. Etichette dell'interfaccia: italiano in `tr()` e traduzioni nelle altre 5 lingue (en, es, fr, de, pt-BR) con parole naturali; «Daily» non si traduce; la guida si chiama SURREXI.
- **Interruttori:** ogni funzione nuova ha la sua voce in `eco/interruttori.js` ed è **ACCESA di default**, tranne Guadagni, pubblicità e acquisti in euro (SPENTI). Se la funzione si regge su un interruttore già esistente, l'app lo rispetta.
- **Licenze:** solo materiale originale o con sola citazione (CC BY, CC0, MIT, Apache, OFL). Mai CC BY-SA / ODbL. Nuove dipendenze: scrivilo in `IDEE.md`, non aggiungerle.
- **Logo:** la «A» di Allusive non si cambia mai (vedi `AGENTS.md`).
- **Non toccare:** produzione, pod, macchine, chiavi, segreti, nulla sull'intelligenza artificiale del gioco o sull'addestramento. Se una voce sembra richiederlo, saltala e scrivilo in `IDEE.md`.
- **Test:** `npm test` (server) e `cd apps/gioco && flutter test && flutter analyze` (app) restano verdi. Un test già rotto non tuo: una riga in `IDEE.md` e avanti.
- **Provare a mano:** `docs/COME_PROVARE.md` (web in locale). Le build iOS le fa chi coordina.
- **PR piccole:** max ~400 righe toccate. Se una voce è più grande, falla a metà e annotalo in `fatte/NNN.md`; la parte rimasta diventa una voce nuova in `IDEE.md`.

## Lista di ripasso schermata (L1–L6)
- **L1 Stati:** caricamento, vuoto, errore con «Riprova», offline. Mai schermo bianco.
- **L2 Testi e lingue:** ogni stringa passa da `tr()`; prova in `de` e `fr` (testi più lunghi) e con testo ingrandito al 130%: niente tagli né overflow.
- **L3 Accessibilità:** `Semantics` su icone e tasti, area tocco ≥ 44 pt, nessun testo sotto `kMinFont`, contrasto ≥ 4,5:1.
- **L4 Dettagli visivi:** allineamenti, spaziature coerenti con `tema.dart`, safe area (notch/home indicator), tastiera che non copre i campi, schermo 320×568 e iPad.
- **L5 Animazioni:** transizioni morbide, nessuna animazione infinita, rispetto di «riduci movimento».
- **L6 Test:** un test di widget che apre la schermata nei tre stati (dati / vuoto / errore) senza eccezioni.
Se trovi un problema fuori dal file della voce, NON correggerlo lì: scrivilo in `CODEX/IDEE.md` (sezione «Problemi trovati»).

## Le voci
### 001 · A · Frase del giorno in Home
- [ ] fatta (vale se esiste `CODEX/fatte/001.md`)

**Obiettivo:** Mostrare nella Home, sotto il saluto, la frase del giorno scritta dal server, nella lingua del giocatore. Una volta al giorno, cache locale con la data.
**Rotta server:** GET `/api/frase-del-giorno?lingua=<codice>` → `{frase…}` (vedi `eco/frase_giorno_5a.js`, dati `eco/frase_giorno_5a.json`)
**File da toccare:** `apps/gioco/lib/schermate/home.dart` (+ nuovo widget `lib/widget/frase_giorno.dart`, nuovo servizio `lib/servizi/frase_giorno.dart`)
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 002 · A · Parola della settimana nella Home e nel Daily
- [ ] fatta (vale se esiste `CODEX/fatte/002.md`)

**Obiettivo:** Mostrare la parola della settimana come chip/riquadro nella Home e una riga nella schermata Daily.
**Rotta server:** GET `/api/parola-settimana?lingua=` → `{version,attivo,…parola}` (`eco/parola_settimana.js`)
**File da toccare:** `home.dart`, `archivio_daily.dart`, nuovo `lib/servizi/parola_settimana.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 003 · A · Modalità della settimana evidenziata
- [ ] fatta (vale se esiste `CODEX/fatte/003.md`)

**Obiettivo:** Mettere in evidenza nella griglia modalità la carta indicata dal server, con la sua etichetta.
**Rotta server:** GET `/api/modalita-settimana?lingua=` → `{attivo,id,<testo>}` (`eco/modalita_settimana.js`)
**File da toccare:** `modalita_hub.dart` (carta con `id` uguale a quello del server riceve bordo/etichetta), nuovo `lib/servizi/modalita_settimana.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 004 · A · Enigma consigliato in Home
- [ ] fatta (vale se esiste `CODEX/fatte/004.md`)

**Obiettivo:** Carta «consigliato» in Home che apre direttamente l'enigma indicato.
**Rotta server:** GET `/api/enigma-consigliato` → `{attivo,…enigma}` (`eco/enigma_consigliato.js`)
**File da toccare:** `home.dart`, nuovo `lib/servizi/enigma_consigliato.dart`; apertura con la stessa funzione che apre un enigma da link (`richiestaSfida`/`partita.dart`)
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** medio: apre una partita, provare che i premi non cambino
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 005 · A · Caso della settimana in Detective
- [ ] fatta (vale se esiste `CODEX/fatte/005.md`)

**Obiettivo:** Riquadro in cima alla schermata Detective con il caso della settimana (copertina, titolo dal server) che apre il caso.
**Rotta server:** GET `/api/caso-settimana` → `{caso}` (`eco/caso_settimana_5a.js`)
**File da toccare:** `detective.dart`, nuovo `lib/servizi/caso_settimana.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 006 · A · Pagina «Novità» con elenco dal server
- [ ] fatta (vale se esiste `CODEX/fatte/006.md`)

**Obiettivo:** Schermata elenco delle novità per la versione installata, raggiungibile da Impostazioni.
**Rotta server:** GET `/api/novita?versione=<versione app>` → `{novita:[…max 5]}` (`eco/novita_app_5a.js`)
**File da toccare:** nuova `lib/schermate/novita.dart`, voce in `impostazioni.dart`, `lib/servizi/novita.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 007 · A · Promemoria per gli ospiti
- [ ] fatta (vale se esiste `CODEX/fatte/007.md`)

**Obiettivo:** Banner chiudibile in Home per l'ospite che invita a creare l'account; una volta chiuso non riappare per 3 giorni.
**Rotta server:** GET `/api/promemoria-ospite` → `{promemoria:[…]}` (`eco/promemoria_ospite_5a.js`)
**File da toccare:** `home.dart`, `lib/widget/pannello_account.dart`, nuovo `lib/servizi/promemoria_ospite.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso: solo per chi NON è registrato
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 008 · A · Aggiornamento obbligatorio / consigliato
- [ ] fatta (vale se esiste `CODEX/fatte/008.md`)

**Obiettivo:** Schermata a tutto schermo «aggiorna l'app» con tasto che apre App Store/Play, mostrata solo se `aggiorna` è vero.
**Rotta server:** GET `/api/versione-minima` → `{attivo,minima,aggiorna,testi}` (`eco/versione_minima.js`)
**File da toccare:** nuova `lib/schermate/aggiorna_app.dart`, `main.dart` (controllo all'avvio), link negozio da `lib/servizi/recensione.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`. Provare con versione app sotto la minima e sopra.
**Rischio:** medio: se sbagli blocchi tutti. Se il server non risponde l'app deve entrare normalmente. Mai bloccare per errore di rete.
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 009 · A · Schermata di manutenzione (503)
- [ ] fatta (vale se esiste `CODEX/fatte/009.md`)

**Obiettivo:** Mostrare una schermata calma con l'ora di fine nel fuso del telefono e riprovo automatico alla scadenza di `retry-after`.
**Rotta server:** qualunque rotta risponde 503 `{codice:"manutenzione",errore,fine}` con `retry-after` (`eco/manutenzione.js`, `rispostaManutenzione`)
**File da toccare:** `lib/servizi/indirizzo_server.dart` o dove sta `server.get/post` (riconoscere il 503), nuova `lib/schermate/manutenzione.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`. Test: risposta 503 finta → compare la schermata con orario di fine locale.
**Rischio:** medio
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta («Manutenzione»)
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 010 · A · Calendario eventi in Home
- [ ] fatta (vale se esiste `CODEX/fatte/010.md`)

**Obiettivo:** Striscia orizzontale di eventi attivi con titolo e fine dal server.
**Rotta server:** GET `/api/eventi` → `{versione,eventi:[…]}` (`eco/eventi_5a.js`, visibili per data)
**File da toccare:** `home.dart`, nuovo `lib/widget/striscia_eventi.dart`, `lib/servizi/eventi.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta («Eventi»)
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 011 · A · Preferenze notifiche per tipo
- [ ] fatta (vale se esiste `CODEX/fatte/011.md`)

**Obiettivo:** Tre interruttori in Impostazioni › Notifiche, salvati sul server. Se il permesso di sistema è negato, spiegarlo con un tasto verso le impostazioni di iOS/Android.
**Rotta server:** GET/POST `/api/acc/preferenze-notifiche` (tipi `daily`, `tornei`, `amici`; `eco/preferenze_5a.js`)
**File da toccare:** `impostazioni.dart`, `lib/servizi/notifiche.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso: solo preferenze
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta (push)

### 012 · A · «Scarica i miei dati»
- [ ] fatta (vale se esiste `CODEX/fatte/012.md`)

**Obiettivo:** Tasto in Impostazioni › Account che scarica il JSON dei propri dati e apre il foglio di condivisione.
**Rotta server:** GET `/api/acc/esporta-dati` (nessun parametro; `eco/esporta_giocatore.js`)
**File da toccare:** `impostazioni.dart`, `lib/servizi/dati_account.dart`, condivisione file con il sistema
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso: sola lettura; mai mostrare chiavi o token
**Interruttore:** nuova voce da aggiungere in `eco/interruttori.js` sezione giocatori (acceso)

### 013 · A · «Rimuovi amico»
- [ ] fatta (vale se esiste `CODEX/fatte/013.md`)

**Obiettivo:** Dalla scheda amico, tasto «Rimuovi» con conferma; l'elenco si aggiorna senza ricaricare tutto.
**Rotta server:** POST `/api/acc/amico-togli {nick|id}` (`worker.js` riga ~4668)
**File da toccare:** `amici.dart`, `lib/servizi/account.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** medio: azione che cancella; chiedere conferma con testo UI
**Interruttore:** nuova voce in `eco/interruttori.js` (acceso)

### 014 · A · Pannello admin: tutte le funzioni della scaletta hanno la loro voce
- [ ] fatta (vale se esiste `CODEX/fatte/014.md`)

**Obiettivo:** controllare che OGNI funzione server con interruttore (elenco in `eco/interruttori.js`) abbia in `apps/gioco/lib/schermate/admin_interruttori.dart` nome e spiegazione comprensibili, e che le pagine HTML admin del server (`worker.js` righe ~8360-8400, link `/api/admin/…`) siano tutte raggiungibili dalla home admin.
**File da toccare:** `eco/interruttori.js`, `docs/INTERRUTTORI.md`, `test/` (test che elenca le voci senza `cosa` o con `cosa` > 140 caratteri)
**Come provarla:** `npm test`
**Rischio:** basso
**Interruttore:** nessuno

### 015 · B · Pallino «nuovo» sulle Novità
- [ ] fatta (vale se esiste `CODEX/fatte/015.md`)

**Obiettivo:** Pallino sulla voce Novità finché ci sono novità non viste; sparisce all'apertura.
**Rotta server:** stessa rotta `/api/novita`
**File da toccare:** `impostazioni.dart`, `home.dart` (icona menu), `lib/servizi/novita.dart` (ultimo visto in `SharedPreferences`)
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** nessun nuovo interruttore (segue quello delle Novità)

### 016 · B · Consigli nella schermata di caricamento
- [ ] fatta (vale se esiste `CODEX/fatte/016.md`)

**Obiettivo:** Mostrare un consiglio (a rotazione) sotto la barra di caricamento.
**Rotta server:** GET `/api/consigli-caricamento` → `{consigli:[…]}` (`eco/consigli_5a.js`)
**File da toccare:** `lib/widget/avvio_allusive.dart`, nuovo `lib/servizi/consigli.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso: il caricamento non deve mai aspettare questa chiamata (timeout 2 s, poi niente consiglio)
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 017 · B · Messaggio «sola lettura»
- [ ] fatta (vale se esiste `CODEX/fatte/017.md`)

**Obiettivo:** Quando il server è in sola lettura mostrare un avviso breve invece di errori generici; giocare offline resta possibile.
**Rotta server:** risposta 503 `{errore,solaLettura:true}` (`eco/sola_lettura_5a.js`)
**File da toccare:** stesso punto del 503 (`servizi/indirizzo_server.dart`), `lib/widget/` banner
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** già esiste in `eco/interruttori.js` (pannello admin › Interruttori), acceso di default dal server: l'app lo rispetta leggendo la risposta («Sola lettura» è il freno d'emergenza: resta SPENTO)
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 018 · B · Dettaglio di un evento
- [ ] fatta (vale se esiste `CODEX/fatte/018.md`)

**Obiettivo:** Pagina dell'evento: descrizione, durata restante, tasto verso la modalità collegata.
**Rotta server:** stessa rotta `/api/eventi`
**File da toccare:** nuova `lib/schermate/evento.dart` (si apre dal tap sulla striscia)
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** segue «Eventi»
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 019 · B · Stato del profilo (frase scelta)
- [ ] fatta (vale se esiste `CODEX/fatte/019.md`)

**Obiettivo:** Scegliere uno stato fra quelli del server e mostrarlo sul profilo (anche agli amici).
**Rotta server:** GET `/api/acc/stati-profilo` → `{frasi:{id:testo}}`; la scelta si salva con `profilo`/`salva` (vedi `eco/stato_profilo_5a.js`, `worker.js` riga ~4486)
**File da toccare:** `profilo.dart`, `lib/schermate/profilo_pubblico` (cerca dove si mostra il profilo altrui in `sociale.dart`), `lib/servizi/account.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** medio: tocca il profilo, provare che salvataggio e lettura funzionino
**Interruttore:** «Stato profilo» (`eco/interruttori.js` id `stato-profilo`)
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 020 · B · Reazioni a fine sfida (invio)
- [ ] fatta (vale se esiste `CODEX/fatte/020.md`)

**Obiettivo:** Dopo una sfida conclusa, barra con le reazioni del server; una sola per sfida.
**Rotta server:** GET `/api/acc/sfida-reazioni`, POST `/api/acc/sfida-reagisci {id,reazione}` (`eco/reazioni_sfide_5a.js`; vale solo fra amici a sfida conclusa)
**File da toccare:** `amici.dart` (lista sfide), `lib/servizi/account.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`. Gli errori 403/409 del server (amicizia, sfida in corso, già inviata) si traducono in testi UI semplici.
**Rischio:** basso
**Interruttore:** «Reazioni alle sfide» (`reazioni-sfide`)
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 021 · B · Reazioni a fine sfida (ricezione)
- [ ] fatta (vale se esiste `CODEX/fatte/021.md`)

**Obiettivo:** Mostrare la reazione ricevuta accanto alla sfida e in Posta se già prevista.
**Rotta server:** nei dati delle sfide la `vistaReazione` (campo reazione) arriva da `/api/acc/sfide`
**File da toccare:** `amici.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** segue «Reazioni alle sfide»
Il testo arriva SEMPRE dal server (campo della risposta): nell'app non scrivere frasi di gioco, solo etichette dell'interfaccia con `tr()`. Se il server risponde 404/204/errore, o `attivo:false`, la schermata/riquadro NON compare (nessun vuoto, nessun errore visibile).

### 022 · B · Condividi la scheda del Daily
- [ ] fatta (vale se esiste `CODEX/fatte/022.md`)

**Obiettivo:** Dopo il Daily, tasto «Condividi» che invia il link `https://cindrime.eu/daily/scheda/…` col foglio di condivisione di sistema.
**Rotta server:** pagina `GET /daily/scheda/<…>` (`eco/daily_scheda.js`: scheda per la condivisione, 6 lingue)
**File da toccare:** `fine.dart` (dopo il Daily), `lib/widget/condividi.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`. Provare che il link si apra nel browser e abbia l'anteprima.
**Rischio:** basso
**Interruttore:** nuova voce in `eco/interruttori.js` (acceso)

### 023 · B · Fasce dei tornei: stato scritto dal server
- [ ] fatta (vale se esiste `CODEX/fatte/023.md`)

**Obiettivo:** Mostrare `statoTesto` e l'orario di inizio convertito nel fuso del telefono su ogni fascia; stato vuoto chiaro se non ci sono fasce.
**Rotta server:** `/api/acc/tornei` → `circuito_annuale.qualifica.fasce[].statoTesto` (`eco/stati_fasce.js`)
**File da toccare:** `tornei_online.dart` righe ~229-250 (`_qualificazioni`)
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** segue «Fasce» (`fasce` in interruttori)

### 024 · B · Limiti amici e club: messaggi chiari
- [ ] fatta (vale se esiste `CODEX/fatte/024.md`)

**Obiettivo:** Quando il server rifiuta per limite raggiunto, mostrare un messaggio UI comprensibile (con il numero dal server) invece dell'errore generico.
**Rotta server:** errori `erroreRotta` di `eco/limite_amici_5a.js` e `limite_club_5a.js` (risposta con `errore`)
**File da toccare:** `amici.dart`, `club.dart`
**Come provarla:** Test Dart (`apps/gioco/test/`) con risposta finta del server nei 3 casi (attiva, spenta, errore) + `cd apps/gioco && flutter test test/<file>`; se tocchi il server anche `npm test`.
**Rischio:** basso
**Interruttore:** «Limite amici» e «Limite club» già in interruttori

### 025 · B · Link di sfida cindrime.eu/e/: schermata d'arrivo
- [ ] fatta (vale se esiste `CODEX/fatte/025.md`)

**Obiettivo:** Rifinire i casi: link scaduto → messaggio chiaro con tasto «Gioca il Daily»; enigma mancante; offline.
**Rotta server:** link `https://cindrime.eu/e/<id>` gestito da `richiestaSfida` (`lib/servizi/sfida_diretta.dart`) e `eco/sfida_diretta.js`
**File da toccare:** `home.dart` (~riga 105), `servizi/sfida_diretta.dart`
**Come provarla:** Test: link valido, scaduto, enigma inesistente
**Rischio:** medio: primo contatto dei nuovi giocatori
**Interruttore:** «Sfida diretta» in interruttori

### 026 · B · Coerenza lingua: inglese
- [ ] fatta (vale se esiste `CODEX/fatte/026.md`)

**Obiettivo:** controllare in `apps/gioco/assets/lingue/` (inglese) che ogni stringa dell'interfaccia abbia la traduzione, che non ci siano frasi lasciate in italiano, segnaposto `{nome}` rotti o maiuscole incoerenti. «Daily» non si traduce mai; la guida si chiama SURREXI. Solo correzioni di forma; nuovi testi di gioco NO.
**File da toccare:** il solo file lingua en + `test/` (test che confronta le chiavi con l'italiano)
**Come provarla:** `npm test` e `cd apps/gioco && flutter test test/lingua*`
**Rischio:** basso
**Interruttore:** nessuno

### 027 · B · Coerenza lingua: spagnolo
- [ ] fatta (vale se esiste `CODEX/fatte/027.md`)

**Obiettivo:** controllare in `apps/gioco/assets/lingue/` (spagnolo) che ogni stringa dell'interfaccia abbia la traduzione, che non ci siano frasi lasciate in italiano, segnaposto `{nome}` rotti o maiuscole incoerenti. «Daily» non si traduce mai; la guida si chiama SURREXI. Solo correzioni di forma; nuovi testi di gioco NO.
**File da toccare:** il solo file lingua es + `test/` (test che confronta le chiavi con l'italiano)
**Come provarla:** `npm test` e `cd apps/gioco && flutter test test/lingua*`
**Rischio:** basso
**Interruttore:** nessuno

### 028 · B · Coerenza lingua: francese
- [ ] fatta (vale se esiste `CODEX/fatte/028.md`)

**Obiettivo:** controllare in `apps/gioco/assets/lingue/` (francese) che ogni stringa dell'interfaccia abbia la traduzione, che non ci siano frasi lasciate in italiano, segnaposto `{nome}` rotti o maiuscole incoerenti. «Daily» non si traduce mai; la guida si chiama SURREXI. Solo correzioni di forma; nuovi testi di gioco NO.
**File da toccare:** il solo file lingua fr + `test/` (test che confronta le chiavi con l'italiano)
**Come provarla:** `npm test` e `cd apps/gioco && flutter test test/lingua*`
**Rischio:** basso
**Interruttore:** nessuno

### 029 · B · Coerenza lingua: tedesco
- [ ] fatta (vale se esiste `CODEX/fatte/029.md`)

**Obiettivo:** controllare in `apps/gioco/assets/lingue/` (tedesco) che ogni stringa dell'interfaccia abbia la traduzione, che non ci siano frasi lasciate in italiano, segnaposto `{nome}` rotti o maiuscole incoerenti. «Daily» non si traduce mai; la guida si chiama SURREXI. Solo correzioni di forma; nuovi testi di gioco NO.
**File da toccare:** il solo file lingua de + `test/` (test che confronta le chiavi con l'italiano)
**Come provarla:** `npm test` e `cd apps/gioco && flutter test test/lingua*`
**Rischio:** basso
**Interruttore:** nessuno

### 030 · B · Coerenza lingua: portoghese del Brasile
- [ ] fatta (vale se esiste `CODEX/fatte/030.md`)

**Obiettivo:** controllare in `apps/gioco/assets/lingue/` (portoghese del Brasile) che ogni stringa dell'interfaccia abbia la traduzione, che non ci siano frasi lasciate in italiano, segnaposto `{nome}` rotti o maiuscole incoerenti. «Daily» non si traduce mai; la guida si chiama SURREXI. Solo correzioni di forma; nuovi testi di gioco NO.
**File da toccare:** il solo file lingua pt-BR + `test/` (test che confronta le chiavi con l'italiano)
**Come provarla:** `npm test` e `cd apps/gioco && flutter test test/lingua*`
**Rischio:** basso
**Interruttore:** nessuno

### 031 · B · Test: nessuna stringa fissa fuori da tr()
- [ ] fatta (vale se esiste `CODEX/fatte/031.md`)

**Obiettivo:** uno script `tool/controlla_stringhe.dart` (o .mjs) che trova in `apps/gioco/lib` i `Text('…')` con italiano fisso non passato da `tr()`, e un elenco in `docs/STRINGHE_FISSE.md`. Poi correggi i primi 30 casi più visibili.
**File da toccare:** `tool/` nuovo, `docs/STRINGHE_FISSE.md`, i file dei casi trovati (max 5 file per PR)
**Come provarla:** esegui lo script e allega l'esito nella PR
**Rischio:** basso
**Interruttore:** nessuno

### 032 · B · Testi lunghi: prova a 130% e tedesco
- [ ] fatta (vale se esiste `CODEX/fatte/032.md`)

**Obiettivo:** test di widget che aprono Home, Partita, Fine, Negozio, Profilo con `textScaleFactor 1.3` e lingua `de`, schermo 320×568: nessun overflow (nessuna striscia giallo/nera). Correggere gli overflow trovati.
**File da toccare:** `apps/gioco/test/testi_lunghi_test.dart` + correzioni minime nelle schermate
**Come provarla:** `cd apps/gioco && flutter test test/testi_lunghi_test.dart`
**Rischio:** basso
**Interruttore:** nessuno

### 033 · B · Grafica: Icone: controllo coerenza di spessore e stile nel gioco
- [ ] fatta (vale se esiste `CODEX/fatte/033.md`)

**Obiettivo:** Elenco in `docs/GRAFICA_ICONE.md` di tutte le icone usate (Material/custom) con quelle fuori stile; correggere le più visibili. Il logo «A» di Allusive NON si cambia.
**File da toccare:** apps/gioco/lib/widget/, apps/gioco/assets/grafica/
**Come provarla:** test dedicato + `flutter analyze`; se serve un'immagine nuova NON crearla: scrivi in `CODEX/IDEE.md` (dimensioni, dove, nome file)
**Rischio:** basso
**Interruttore:** nessuno

### 034 · B · Grafica: Immagini: peso e formato
- [ ] fatta (vale se esiste `CODEX/fatte/034.md`)

**Obiettivo:** Script che elenca le immagini di `apps/gioco/assets/` sopra 300 KB e quelle non webp/jpg dove potrebbero esserlo; riduci le 10 più pesanti senza perdita visibile. Niente immagini nuove.
**File da toccare:** tool/, apps/gioco/assets/grafica/
**Come provarla:** test dedicato + `flutter analyze`; se serve un'immagine nuova NON crearla: scrivi in `CODEX/IDEE.md` (dimensioni, dove, nome file)
**Rischio:** basso
**Interruttore:** nessuno

### 035 · B · Grafica: Stati vuoti illustrati
- [ ] fatta (vale se esiste `CODEX/fatte/035.md`)

**Obiettivo:** Per Amici, Posta, Club, Archivio Daily, Detective: uno stato vuoto uniforme (immagine esistente + frase dal catalogo `tr()` + tasto). Usare le immagini già presenti; se serve un'immagine nuova, scrivere in `CODEX/IDEE.md` dimensioni e nome file.
**File da toccare:** apps/gioco/lib/widget/stato_vuoto.dart (nuovo)
**Come provarla:** test dedicato + `flutter analyze`; se serve un'immagine nuova NON crearla: scrivi in `CODEX/IDEE.md` (dimensioni, dove, nome file)
**Rischio:** basso
**Interruttore:** nessuno

### 036 · B · Grafica: Skeleton di caricamento
- [ ] fatta (vale se esiste `CODEX/fatte/036.md`)

**Obiettivo:** Widget riutilizzabile `Scheletro` al posto degli spinner nelle liste (Classifica, Amici, Posta, Storico). Rispetta «riduci movimento».
**File da toccare:** apps/gioco/lib/widget/scheletro.dart (nuovo) + 1 schermata per PR
**Come provarla:** test dedicato + `flutter analyze`; se serve un'immagine nuova NON crearla: scrivi in `CODEX/IDEE.md` (dimensioni, dove, nome file)
**Rischio:** basso
**Interruttore:** nessuno

### 037 · B · Grafica: Contrasto colori: controllo automatico
- [ ] fatta (vale se esiste `CODEX/fatte/037.md`)

**Obiettivo:** Test che calcola il contrasto fra i colori di testo e sfondo in `tema.dart` e in `cosmetici.dart` per tutti i temi/feste: tutti ≥ 4,5:1 per testo normale.
**File da toccare:** apps/gioco/test/contrasto_test.dart, apps/gioco/lib/tema.dart
**Come provarla:** test dedicato + `flutter analyze`; se serve un'immagine nuova NON crearla: scrivi in `CODEX/IDEE.md` (dimensioni, dove, nome file)
**Rischio:** basso
**Interruttore:** nessuno

### 038 · B · Grafica: Temi delle feste: anteprima di controllo
- [ ] fatta (vale se esiste `CODEX/fatte/038.md`)

**Obiettivo:** Pagina di prova (solo debug, non in produzione) che mostra Home con ogni tema festa (`temi_feste`), per controllare a colpo d'occhio tagli e leggibilità. Se trovi problemi, correggili.
**File da toccare:** apps/gioco/lib/schermate/studio_vfx.dart o nuovo file debug
**Come provarla:** test dedicato + `flutter analyze`; se serve un'immagine nuova NON crearla: scrivi in `CODEX/IDEE.md` (dimensioni, dove, nome file)
**Rischio:** basso
**Interruttore:** nessuno

### 039 · B · Grafica: Barra inferiore e schede: coerenza
- [ ] fatta (vale se esiste `CODEX/fatte/039.md`)

**Obiettivo:** Ripasso della barra di navigazione: stato selezionato, badge numerici, area tocco ≥ 44 pt, safe area su iPhone con home indicator.
**File da toccare:** apps/gioco/lib/widget/barra_grafica.dart
**Come provarla:** test dedicato + `flutter analyze`; se serve un'immagine nuova NON crearla: scrivi in `CODEX/IDEE.md` (dimensioni, dove, nome file)
**Rischio:** basso
**Interruttore:** nessuno

### 040 · B · Grafica: Orbi e animazioni: costo energetico
- [ ] fatta (vale se esiste `CODEX/fatte/040.md`)

**Obiettivo:** Controllare `orbi.dart`, `nascita_orbe.dart`, `particelle_festa.dart`: nessuna animazione infinita fuori schermo, fermarsi quando l'app va in background, frame rate dimezzato con risparmio energetico (iPhone che si scalda: vedi `docs/` calore).
**File da toccare:** apps/gioco/lib/widget/
**Come provarla:** test dedicato + `flutter analyze`; se serve un'immagine nuova NON crearla: scrivi in `CODEX/IDEE.md` (dimensioni, dove, nome file)
**Rischio:** basso
**Interruttore:** nessuno

### 041 · B · Grafica: Avvio e splash: nessun lampo bianco
- [ ] fatta (vale se esiste `CODEX/fatte/041.md`)

**Obiettivo:** Verificare che dal tocco sull'icona alla Home non ci siano flash di colore sbagliato (launch screen iOS, sfondo Flutter, tema scuro).
**File da toccare:** apps/gioco/ios_extra/, apps/gioco/lib/main.dart
**Come provarla:** test dedicato + `flutter analyze`; se serve un'immagine nuova NON crearla: scrivi in `CODEX/IDEE.md` (dimensioni, dove, nome file)
**Rischio:** basso
**Interruttore:** nessuno

### 042 · B · Grafica: Anteprime di condivisione
- [ ] fatta (vale se esiste `CODEX/fatte/042.md`)

**Obiettivo:** Controllo delle immagini/testi delle anteprime (link `/e/`, `/daily/scheda/`): dimensioni 1200×630, testo leggibile, 6 lingue. Il logo «A» non si cambia.
**File da toccare:** eco/daily_scheda.js, worker.js (pagine anteprima)
**Come provarla:** test dedicato + `flutter analyze`; se serve un'immagine nuova NON crearla: scrivi in `CODEX/IDEE.md` (dimensioni, dove, nome file)
**Rischio:** basso
**Interruttore:** nessuno

### 043 · B · Server/test: Contratti delle rotte nuove
- [ ] fatta (vale se esiste `CODEX/fatte/043.md`)

**Obiettivo:** Aggiungere a `test/contratti_pubblici_5a.test.mjs` e `docs/CONTRATTI_PUBBLICI_5A.md` le rotte `/api/frase-del-giorno`, `/api/parola-settimana`, `/api/modalita-settimana`, `/api/enigma-consigliato`, `/api/caso-settimana`, `/api/novita`, `/api/consigli-caricamento`, `/api/promemoria-ospite`, `/api/versione-minima`: campi di primo livello e comportamento a interruttore spento.
**File da toccare:** `test/` (file nuovi), `docs/` (file nuovo o la riga indicata)
**Come provarla:** `npm test` (usare `--test-concurrency=3`)
**Rischio:** basso (solo test e documenti)
**Interruttore:** nessuno

### 044 · B · Server/test: Rotte pubbliche: tempo di risposta
- [ ] fatta (vale se esiste `CODEX/fatte/044.md`)

**Obiettivo:** Test con storage finto che misura il numero di letture per rotta pubblica; nessuna deve fare più di 3 letture. Elenco in `docs/COPERTURA_ROTTE`.
**File da toccare:** `test/` (file nuovi), `docs/` (file nuovo o la riga indicata)
**Come provarla:** `npm test` (usare `--test-concurrency=3`)
**Rischio:** basso (solo test e documenti)
**Interruttore:** nessuno

### 045 · B · Server/test: Test fusi orari dei tornei
- [ ] fatta (vale se esiste `CODEX/fatte/045.md`)

**Obiettivo:** Test su `eco/qualificazioni.js` e `eco/stati_fasce.js` con fusi USA/Brasile/Giappone/Nuova Zelanda e cambio ora legale: orari locali corretti.
**File da toccare:** `test/` (file nuovi), `docs/` (file nuovo o la riga indicata)
**Come provarla:** `npm test` (usare `--test-concurrency=3`)
**Rischio:** basso (solo test e documenti)
**Interruttore:** nessuno

### 046 · B · Server/test: Test economia: nessuna moneta dal nulla
- [ ] fatta (vale se esiste `CODEX/fatte/046.md`)

**Obiettivo:** Test che riproducono sfide, Daily, premi e rimborsi in sequenza e verificano che il totale delle monete torni (`eco/ledger.js`, `eco/coerenza_monete_5a.js`).
**File da toccare:** `test/` (file nuovi), `docs/` (file nuovo o la riga indicata)
**Come provarla:** `npm test` (usare `--test-concurrency=3`)
**Rischio:** basso (solo test e documenti)
**Interruttore:** nessuno

### 047 · B · Server/test: Test sicurezza: rotte admin chiuse
- [ ] fatta (vale se esiste `CODEX/fatte/047.md`)

**Obiettivo:** Test che chiamano ogni rotta `/api/admin/*` e `/api/gestione/*` senza chiave e con chiave sbagliata: sempre 401/403, mai dati.
**File da toccare:** `test/` (file nuovi), `docs/` (file nuovo o la riga indicata)
**Come provarla:** `npm test` (usare `--test-concurrency=3`)
**Rischio:** basso (solo test e documenti)
**Interruttore:** nessuno

### 048 · B · Server/test: Test sicurezza: input estremi
- [ ] fatta (vale se esiste `CODEX/fatte/048.md`)

**Obiettivo:** Test con corpi enormi, Unicode strano, emoji e stringhe di 10.000 caratteri sulle rotte `/api/acc/*` (nick, parere, segnala-problema): sempre 400 pulito, mai 500.
**File da toccare:** `test/` (file nuovi), `docs/` (file nuovo o la riga indicata)
**Come provarla:** `npm test` (usare `--test-concurrency=3`)
**Rischio:** basso (solo test e documenti)
**Interruttore:** nessuno

### 049 · B · Server/test: Documento «Rotte dell'app»
- [ ] fatta (vale se esiste `CODEX/fatte/049.md`)

**Obiettivo:** `docs/ROTTE_APP.md`: tabella di ogni rotta usata dall'app (file Dart che la chiama, risposta, cosa mostra). Generata a mano dai file Dart e dal worker.
**File da toccare:** `test/` (file nuovi), `docs/` (file nuovo o la riga indicata)
**Come provarla:** `npm test` (usare `--test-concurrency=3`)
**Rischio:** basso (solo test e documenti)
**Interruttore:** nessuno

### 050 · B · Server/test: Interruttori: tabella aggiornata
- [ ] fatta (vale se esiste `CODEX/fatte/050.md`)

**Obiettivo:** Aggiornare `docs/INTERRUTTORI.md` con tutte le voci attuali di `eco/interruttori.js` (id, sezione, predefinito, cosa fa) e un test che fallisce se una voce manca nella tabella.
**File da toccare:** `test/` (file nuovi), `docs/` (file nuovo o la riga indicata)
**Come provarla:** `npm test` (usare `--test-concurrency=3`)
**Rischio:** basso (solo test e documenti)
**Interruttore:** nessuno

### 051 · B · Trasversale: Accessibilità: VoiceOver sulle azioni principali
- [ ] fatta (vale se esiste `CODEX/fatte/051.md`)

**Obiettivo:** Etichette `Semantics` su Home, Partita, Fine, Negozio, Profilo: ogni icona-tasto ha un'etichetta; l'ordine di lettura è logico.
**File da toccare:** i file delle schermate indicate (una PR per gruppo di max 5 file) + test in `apps/gioco/test/`
**Come provarla:** `cd apps/gioco && flutter test && flutter analyze`
**Rischio:** basso/medio
**Interruttore:** nessuno

### 052 · B · Trasversale: Accessibilità: «Riduci movimento»
- [ ] fatta (vale se esiste `CODEX/fatte/052.md`)

**Obiettivo:** Quando il sistema chiede meno movimento, spegnere particelle, parallasse e animazioni lunghe.
**File da toccare:** i file delle schermate indicate (una PR per gruppo di max 5 file) + test in `apps/gioco/test/`
**Come provarla:** `cd apps/gioco && flutter test && flutter analyze`
**Rischio:** basso/medio
**Interruttore:** nessuno

### 053 · B · Trasversale: Accessibilità: contrasto e dimensione testi minima
- [ ] fatta (vale se esiste `CODEX/fatte/053.md`)

**Obiettivo:** Verificare che nessun testo sia sotto `kMinFont` (tema.dart `minima`) e che i colori di errore/avviso abbiano contrasto sufficiente.
**File da toccare:** i file delle schermate indicate (una PR per gruppo di max 5 file) + test in `apps/gioco/test/`
**Come provarla:** `cd apps/gioco && flutter test && flutter analyze`
**Rischio:** basso/medio
**Interruttore:** nessuno

### 054 · B · Trasversale: Tastiera: campi non coperti
- [ ] fatta (vale se esiste `CODEX/fatte/054.md`)

**Obiettivo:** Su ogni schermata con campo di testo (login, nick, parere, chat club): il campo resta visibile con la tastiera aperta, invio chiude/invia come previsto.
**File da toccare:** i file delle schermate indicate (una PR per gruppo di max 5 file) + test in `apps/gioco/test/`
**Come provarla:** `cd apps/gioco && flutter test && flutter analyze`
**Rischio:** basso/medio
**Interruttore:** nessuno

### 055 · B · Trasversale: Schermi piccoli e grandi
- [ ] fatta (vale se esiste `CODEX/fatte/055.md`)

**Obiettivo:** Prova a 320×568 (iPhone SE) e iPad: niente elementi fuori schermo; nei tablet contenuto centrato con larghezza massima.
**File da toccare:** i file delle schermate indicate (una PR per gruppo di max 5 file) + test in `apps/gioco/test/`
**Come provarla:** `cd apps/gioco && flutter test && flutter analyze`
**Rischio:** basso/medio
**Interruttore:** nessuno

### 056 · B · Trasversale: Offline: ogni schermata si comporta bene
- [ ] fatta (vale se esiste `CODEX/fatte/056.md`)

**Obiettivo:** Elenco delle schermate che chiamano il server e comportamento senza rete: messaggio chiaro, nessun blocco, riprova automatica al ritorno della rete.
**File da toccare:** i file delle schermate indicate (una PR per gruppo di max 5 file) + test in `apps/gioco/test/`
**Come provarla:** `cd apps/gioco && flutter test && flutter analyze`
**Rischio:** basso/medio
**Interruttore:** nessuno

### 057 · B · Trasversale: Prestazioni: avvio a freddo
- [ ] fatta (vale se esiste `CODEX/fatte/057.md`)

**Obiettivo:** Misura e ridurre il tempo fino alla Home: rimandare dopo il primo frame ciò che non serve subito (`servizi/dati.dart` carica molte cose all'avvio).
**File da toccare:** i file delle schermate indicate (una PR per gruppo di max 5 file) + test in `apps/gioco/test/`
**Come provarla:** `cd apps/gioco && flutter test && flutter analyze`
**Rischio:** basso/medio
**Interruttore:** nessuno

### 058 · B · Trasversale: Prestazioni: liste lunghe
- [ ] fatta (vale se esiste `CODEX/fatte/058.md`)

**Obiettivo:** Classifiche, Posta, Storico: `ListView.builder`, immagini con `cacheWidth`, nessun rebuild dell'intera lista a ogni tick.
**File da toccare:** i file delle schermate indicate (una PR per gruppo di max 5 file) + test in `apps/gioco/test/`
**Come provarla:** `cd apps/gioco && flutter test && flutter analyze`
**Rischio:** basso/medio
**Interruttore:** nessuno

### 059 · B · Trasversale: Notifiche: testi e destinazioni
- [ ] fatta (vale se esiste `CODEX/fatte/059.md`)

**Obiettivo:** Per ogni tipo di notifica (`servizi/notifiche.dart`) verificare che il tocco apra la schermata giusta anche a app chiusa.
**File da toccare:** i file delle schermate indicate (una PR per gruppo di max 5 file) + test in `apps/gioco/test/`
**Come provarla:** `cd apps/gioco && flutter test && flutter analyze`
**Rischio:** basso/medio
**Interruttore:** nessuno

### 060 · B · Trasversale: Deep link: tutti i casi
- [ ] fatta (vale se esiste `CODEX/fatte/060.md`)

**Obiettivo:** `/e/…`, `/a/…`, `affinity://enigma/…`, `/daily/scheda/…`: test su link validi, vuoti, malformati, lunghi.
**File da toccare:** i file delle schermate indicate (una PR per gruppo di max 5 file) + test in `apps/gioco/test/`
**Come provarla:** `cd apps/gioco && flutter test && flutter analyze`
**Rischio:** basso/medio
**Interruttore:** nessuno

### 061 · C · Diario di Surrexi: lingua di ripiego visibile
- [ ] fatta (vale se esiste `CODEX/fatte/061.md`)

**Obiettivo:** Se la pagina è in un'altra lingua (`linguaDa`), mostrare una riga UI che lo dice.
**Rotta server:** `/api/diario?lingua=` → `{lingua,linguaDa,pagine,questa}`
**File da toccare:** `diario.dart` (riga ~35)
**Come provarla:** Test con `linguaDa` diverso da `lingua`
**Rischio:** basso
**Interruttore:** nessuno

### 062 · C · Archivio stagioni: stati vuoti e errori
- [ ] fatta (vale se esiste `CODEX/fatte/062.md`)

**Obiettivo:** Archivio con stato vuoto, errore con riprova e scorrimento fluido.
**Rotta server:** `/api/stagioni` (`eco/archivio_stagioni_5a.js`)
**File da toccare:** `stagione.dart`, `lib/servizi/stagioni.dart`
**Come provarla:** Test con archivio vuoto, errore e 1 stagione
**Rischio:** basso
**Interruttore:** «Archivio stagioni» in interruttori

### 063 · C · Badge: piazzamento e rapporto visibili
- [ ] fatta (vale se esiste `CODEX/fatte/063.md`)

**Obiettivo:** Verificare nel codice che ogni badge che il server assegna abbia icona, nome e descrizione nell'app; per quelli mancanti scrivere in `CODEX/IDEE.md` (non inventare testi).
**Rotta server:** server `eco/badge_6a.js` (`conta`, `piazzamento`) → dati nel profilo (`/api/acc/profilo`)
**File da toccare:** `bacheca.dart`, `profilo.dart`
**Come provarla:** Test con profilo che ha badge nuovi
**Rischio:** basso
**Interruttore:** «Badge» in interruttori

### 064 · C · Ripasso schermata: Home — parte A
- [ ] fatta (vale se esiste `CODEX/fatte/064.md`)

**Obiettivo:** ripasso di stati (L1), testi e lingue (L2), accessibilità (L3) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/home.dart` (+ `apps/gioco/test/ripasso_home_a_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_home_a_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 065 · C · Ripasso schermata: Home — parte B
- [ ] fatta (vale se esiste `CODEX/fatte/065.md`)

**Obiettivo:** ripasso di dettagli visivi (L4), animazioni (L5), test (L6) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/home.dart` (+ `apps/gioco/test/ripasso_home_b_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_home_b_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso (la parte B parte dal ramo della parte A: stesso file, non in parallelo)
**Interruttore:** nessuno

### 066 · C · Ripasso schermata: Partita — parte A
- [ ] fatta (vale se esiste `CODEX/fatte/066.md`)

**Obiettivo:** ripasso di stati (L1), testi e lingue (L2), accessibilità (L3) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/partita.dart` (+ `apps/gioco/test/ripasso_partita_a_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_partita_a_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 067 · C · Ripasso schermata: Partita — parte B
- [ ] fatta (vale se esiste `CODEX/fatte/067.md`)

**Obiettivo:** ripasso di dettagli visivi (L4), animazioni (L5), test (L6) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/partita.dart` (+ `apps/gioco/test/ripasso_partita_b_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_partita_b_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso (la parte B parte dal ramo della parte A: stesso file, non in parallelo)
**Interruttore:** nessuno

### 068 · C · Ripasso schermata: Fine partita
- [ ] fatta (vale se esiste `CODEX/fatte/068.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/fine.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_fine_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_fine_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 069 · C · Ripasso schermata: Modalità (carte e partite) — parte A
- [ ] fatta (vale se esiste `CODEX/fatte/069.md`)

**Obiettivo:** ripasso di stati (L1), testi e lingue (L2), accessibilità (L3) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/modalita.dart` (+ `apps/gioco/test/ripasso_modalita_a_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_modalita_a_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 070 · C · Ripasso schermata: Modalità (carte e partite) — parte B
- [ ] fatta (vale se esiste `CODEX/fatte/070.md`)

**Obiettivo:** ripasso di dettagli visivi (L4), animazioni (L5), test (L6) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/modalita.dart` (+ `apps/gioco/test/ripasso_modalita_b_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_modalita_b_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso (la parte B parte dal ramo della parte A: stesso file, non in parallelo)
**Interruttore:** nessuno

### 071 · C · Ripasso schermata: Hub modalità
- [ ] fatta (vale se esiste `CODEX/fatte/071.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/modalita_hub.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_modalita_hub_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_modalita_hub_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 072 · C · Ripasso schermata: Tornei online — parte A
- [ ] fatta (vale se esiste `CODEX/fatte/072.md`)

**Obiettivo:** ripasso di stati (L1), testi e lingue (L2), accessibilità (L3) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/tornei_online.dart` (+ `apps/gioco/test/ripasso_tornei_online_a_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_tornei_online_a_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 073 · C · Ripasso schermata: Tornei online — parte B
- [ ] fatta (vale se esiste `CODEX/fatte/073.md`)

**Obiettivo:** ripasso di dettagli visivi (L4), animazioni (L5), test (L6) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/tornei_online.dart` (+ `apps/gioco/test/ripasso_tornei_online_b_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_tornei_online_b_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso (la parte B parte dal ramo della parte A: stesso file, non in parallelo)
**Interruttore:** nessuno

### 074 · C · Ripasso schermata: Torneo serale
- [ ] fatta (vale se esiste `CODEX/fatte/074.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/torneo_serale.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_torneo_serale_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_torneo_serale_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 075 · C · Ripasso schermata: Profilo — parte A
- [ ] fatta (vale se esiste `CODEX/fatte/075.md`)

**Obiettivo:** ripasso di stati (L1), testi e lingue (L2), accessibilità (L3) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/profilo.dart` (+ `apps/gioco/test/ripasso_profilo_a_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_profilo_a_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 076 · C · Ripasso schermata: Profilo — parte B
- [ ] fatta (vale se esiste `CODEX/fatte/076.md`)

**Obiettivo:** ripasso di dettagli visivi (L4), animazioni (L5), test (L6) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/profilo.dart` (+ `apps/gioco/test/ripasso_profilo_b_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_profilo_b_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso (la parte B parte dal ramo della parte A: stesso file, non in parallelo)
**Interruttore:** nessuno

### 077 · C · Ripasso schermata: Negozio
- [ ] fatta (vale se esiste `CODEX/fatte/077.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/negozio.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_negozio_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_negozio_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 078 · C · Ripasso schermata: Bacheca (badge, medaglie, trofei)
- [ ] fatta (vale se esiste `CODEX/fatte/078.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/bacheca.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_bacheca_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_bacheca_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 079 · C · Ripasso schermata: Amici e sfide — parte A
- [ ] fatta (vale se esiste `CODEX/fatte/079.md`)

**Obiettivo:** ripasso di stati (L1), testi e lingue (L2), accessibilità (L3) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/amici.dart` (+ `apps/gioco/test/ripasso_amici_a_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_amici_a_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 080 · C · Ripasso schermata: Amici e sfide — parte B
- [ ] fatta (vale se esiste `CODEX/fatte/080.md`)

**Obiettivo:** ripasso di dettagli visivi (L4), animazioni (L5), test (L6) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/amici.dart` (+ `apps/gioco/test/ripasso_amici_b_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_amici_b_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso (la parte B parte dal ramo della parte A: stesso file, non in parallelo)
**Interruttore:** nessuno

### 081 · C · Ripasso schermata: Club — parte A
- [ ] fatta (vale se esiste `CODEX/fatte/081.md`)

**Obiettivo:** ripasso di stati (L1), testi e lingue (L2), accessibilità (L3) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/club.dart` (+ `apps/gioco/test/ripasso_club_a_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_club_a_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 082 · C · Ripasso schermata: Club — parte B
- [ ] fatta (vale se esiste `CODEX/fatte/082.md`)

**Obiettivo:** ripasso di dettagli visivi (L4), animazioni (L5), test (L6) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/club.dart` (+ `apps/gioco/test/ripasso_club_b_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_club_b_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso (la parte B parte dal ramo della parte A: stesso file, non in parallelo)
**Interruttore:** nessuno

### 083 · C · Ripasso schermata: Lega
- [ ] fatta (vale se esiste `CODEX/fatte/083.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/lega.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_lega_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_lega_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 084 · C · Ripasso schermata: Stagione
- [ ] fatta (vale se esiste `CODEX/fatte/084.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/stagione.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_stagione_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_stagione_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 085 · C · Ripasso schermata: Posta
- [ ] fatta (vale se esiste `CODEX/fatte/085.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/posta.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_posta_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_posta_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 086 · C · Ripasso schermata: Impostazioni — parte A
- [ ] fatta (vale se esiste `CODEX/fatte/086.md`)

**Obiettivo:** ripasso di stati (L1), testi e lingue (L2), accessibilità (L3) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/impostazioni.dart` (+ `apps/gioco/test/ripasso_impostazioni_a_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_impostazioni_a_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso
**Interruttore:** nessuno

### 087 · C · Ripasso schermata: Impostazioni — parte B
- [ ] fatta (vale se esiste `CODEX/fatte/087.md`)

**Obiettivo:** ripasso di dettagli visivi (L4), animazioni (L5), test (L6) per questa schermata (vedi **Lista di ripasso**).
**File da toccare:** `apps/gioco/lib/schermate/impostazioni.dart` (+ `apps/gioco/test/ripasso_impostazioni_b_test.dart`)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_impostazioni_b_test.dart`; `flutter analyze` senza nuovi avvisi
**Rischio:** basso (la parte B parte dal ramo della parte A: stesso file, non in parallelo)
**Interruttore:** nessuno

### 088 · C · Ripasso schermata: Detective
- [ ] fatta (vale se esiste `CODEX/fatte/088.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/detective.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_detective_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_detective_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 089 · C · Ripasso schermata: Diario
- [ ] fatta (vale se esiste `CODEX/fatte/089.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/diario.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_diario_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_diario_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 090 · C · Ripasso schermata: Storie
- [ ] fatta (vale se esiste `CODEX/fatte/090.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/storie.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_storie_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_storie_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 091 · C · Ripasso schermata: Avventura
- [ ] fatta (vale se esiste `CODEX/fatte/091.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/avventura.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_avventura_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_avventura_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 092 · C · Ripasso schermata: Espansione avventura
- [ ] fatta (vale se esiste `CODEX/fatte/092.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/avventura_espansione.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_avventura_espansione_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_avventura_espansione_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 093 · C · Ripasso schermata: Progetto avventura
- [ ] fatta (vale se esiste `CODEX/fatte/093.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/progetto_avventura.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_progetto_avventura_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_progetto_avventura_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 094 · C · Ripasso schermata: Espansioni
- [ ] fatta (vale se esiste `CODEX/fatte/094.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/espansioni.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_espansioni_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_espansioni_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 095 · C · Ripasso schermata: Archivio Daily
- [ ] fatta (vale se esiste `CODEX/fatte/095.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/archivio_daily.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_archivio_daily_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_archivio_daily_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 096 · C · Ripasso schermata: Allenamento
- [ ] fatta (vale se esiste `CODEX/fatte/096.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/allenamento.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_allenamento_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_allenamento_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 097 · C · Ripasso schermata: Temi allenamento
- [ ] fatta (vale se esiste `CODEX/fatte/097.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/allenamento_temi.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_allenamento_temi_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_allenamento_temi_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 098 · C · Ripasso schermata: Altre modalità
- [ ] fatta (vale se esiste `CODEX/fatte/098.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/altre_modalita.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_altre_modalita_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_altre_modalita_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 099 · C · Ripasso schermata: Categorie
- [ ] fatta (vale se esiste `CODEX/fatte/099.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/categorie.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_categorie_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_categorie_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 100 · C · Ripasso schermata: Competizioni
- [ ] fatta (vale se esiste `CODEX/fatte/100.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/competizioni_hub.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_competizioni_hub_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_competizioni_hub_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 101 · C · Ripasso schermata: Costellazione personale
- [ ] fatta (vale se esiste `CODEX/fatte/101.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/costellazione_personale.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_costellazione_personale_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_costellazione_personale_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 102 · C · Ripasso schermata: Crediti
- [ ] fatta (vale se esiste `CODEX/fatte/102.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/crediti.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_crediti_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_crediti_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 103 · C · Ripasso schermata: Filo
- [ ] fatta (vale se esiste `CODEX/fatte/103.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/filo.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_filo_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_filo_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 104 · C · Ripasso schermata: Infinito
- [ ] fatta (vale se esiste `CODEX/fatte/104.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/infinito.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_infinito_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_infinito_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 105 · C · Ripasso schermata: Mappa
- [ ] fatta (vale se esiste `CODEX/fatte/105.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/mappa.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_mappa_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_mappa_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 106 · C · Ripasso schermata: Minigiochi
- [ ] fatta (vale se esiste `CODEX/fatte/106.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/minigiochi.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_minigiochi_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_minigiochi_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 107 · C · Ripasso schermata: Online
- [ ] fatta (vale se esiste `CODEX/fatte/107.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/online.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_online_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_online_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 108 · C · Ripasso schermata: Party
- [ ] fatta (vale se esiste `CODEX/fatte/108.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/party.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_party_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_party_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 109 · C · Ripasso schermata: Party hub
- [ ] fatta (vale se esiste `CODEX/fatte/109.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/party_hub.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_party_hub_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_party_hub_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 110 · C · Ripasso schermata: Prova di grado
- [ ] fatta (vale se esiste `CODEX/fatte/110.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/prova.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_prova_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_prova_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 111 · C · Ripasso schermata: Raccolta
- [ ] fatta (vale se esiste `CODEX/fatte/111.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/raccolta.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_raccolta_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_raccolta_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 112 · C · Ripasso schermata: Rivali
- [ ] fatta (vale se esiste `CODEX/fatte/112.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/rivali.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_rivali_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_rivali_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 113 · C · Ripasso schermata: Ruota
- [ ] fatta (vale se esiste `CODEX/fatte/113.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/ruota.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_ruota_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_ruota_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 114 · C · Ripasso schermata: Sociale
- [ ] fatta (vale se esiste `CODEX/fatte/114.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/sociale.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_sociale_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_sociale_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 115 · C · Ripasso schermata: Stanze
- [ ] fatta (vale se esiste `CODEX/fatte/115.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/stanze.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_stanze_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_stanze_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 116 · C · Ripasso schermata: Tutorial
- [ ] fatta (vale se esiste `CODEX/fatte/116.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/tutorial.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_tutorial_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_tutorial_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 117 · C · Ripasso schermata: Benvenuto
- [ ] fatta (vale se esiste `CODEX/fatte/117.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/benvenuto.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_benvenuto_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_benvenuto_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 118 · C · Ripasso schermata: Intro
- [ ] fatta (vale se esiste `CODEX/fatte/118.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/intro.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_intro_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_intro_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 119 · C · Ripasso schermata: Sblocco classica
- [ ] fatta (vale se esiste `CODEX/fatte/119.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/sblocco_classica.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_sblocco_classica_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_sblocco_classica_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 120 · C · Ripasso schermata: Sblocco classificata
- [ ] fatta (vale se esiste `CODEX/fatte/120.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/sblocco_classificata.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_sblocco_classificata_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_sblocco_classificata_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 121 · C · Ripasso schermata: Revisione cieca
- [ ] fatta (vale se esiste `CODEX/fatte/121.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/revisione_cieca.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_revisione_cieca_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_revisione_cieca_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 122 · C · Ripasso schermata: Studio effetti
- [ ] fatta (vale se esiste `CODEX/fatte/122.md`)

**Obiettivo:** Ripasso completo con la **Lista di ripasso** (sotto, L1–L6). Apri la schermata in tutti gli stati e correggi ciò che trovi.
**File da toccare:** `apps/gioco/lib/schermate/studio_vfx.dart` (+ un solo file di test nuovo `apps/gioco/test/ripasso_studio_vfx_test.dart`; nessun altro file condiviso)
**Come provarla:** `cd apps/gioco && flutter test test/ripasso_studio_vfx_test.dart`; poi `flutter analyze` senza nuovi avvisi
**Rischio:** basso (solo rifiniture, nessun cambio di regole o premi)
**Interruttore:** nessuno (non cambia funzioni)

### 123 · C · Ripasso admin: Home admin (file molto grande: ripassare per sezioni, una PR per sezione, max 400 righe toccate)
- [ ] fatta (vale se esiste `CODEX/fatte/123.md`)

**Obiettivo:** rendere il pannello leggibile da un non programmatore: titoli chiari, ogni interruttore con nome e spiegazione in una riga, stati vuoti/errori con riprova, nessun testo tagliato su schermo piccolo, tasti pericolosi con conferma.
**File da toccare:** `apps/gioco/lib/schermate/admin.dart` (+ test dedicato in `apps/gioco/test/`)
**Come provarla:** `cd apps/gioco && flutter test test/admin_*`; `flutter analyze`
**Rischio:** basso (solo presentazione; non cambiare le chiamate al server)
**Interruttore:** nessuno

### 124 · C · Ripasso admin: Scheda Interruttori
- [ ] fatta (vale se esiste `CODEX/fatte/124.md`)

**Obiettivo:** rendere il pannello leggibile da un non programmatore: titoli chiari, ogni interruttore con nome e spiegazione in una riga, stati vuoti/errori con riprova, nessun testo tagliato su schermo piccolo, tasti pericolosi con conferma.
**File da toccare:** `apps/gioco/lib/schermate/admin_interruttori.dart` (+ test dedicato in `apps/gioco/test/`)
**Come provarla:** `cd apps/gioco && flutter test test/admin_*`; `flutter analyze`
**Rischio:** basso (solo presentazione; non cambiare le chiamate al server)
**Interruttore:** nessuno

### 125 · C · Ripasso admin: Diagnostica
- [ ] fatta (vale se esiste `CODEX/fatte/125.md`)

**Obiettivo:** rendere il pannello leggibile da un non programmatore: titoli chiari, ogni interruttore con nome e spiegazione in una riga, stati vuoti/errori con riprova, nessun testo tagliato su schermo piccolo, tasti pericolosi con conferma.
**File da toccare:** `apps/gioco/lib/schermate/admin_diagnostica.dart` (+ test dedicato in `apps/gioco/test/`)
**Come provarla:** `cd apps/gioco && flutter test test/admin_*`; `flutter analyze`
**Rischio:** basso (solo presentazione; non cambiare le chiamate al server)
**Interruttore:** nessuno

### 126 · C · Ripasso admin: Modifica aspetto
- [ ] fatta (vale se esiste `CODEX/fatte/126.md`)

**Obiettivo:** rendere il pannello leggibile da un non programmatore: titoli chiari, ogni interruttore con nome e spiegazione in una riga, stati vuoti/errori con riprova, nessun testo tagliato su schermo piccolo, tasti pericolosi con conferma.
**File da toccare:** `apps/gioco/lib/schermate/admin_aspetto.dart` (+ test dedicato in `apps/gioco/test/`)
**Come provarla:** `cd apps/gioco && flutter test test/admin_*`; `flutter analyze`
**Rischio:** basso (solo presentazione; non cambiare le chiamate al server)
**Interruttore:** nessuno

### 127 · C · Ripasso admin: Copertine dei casi
- [ ] fatta (vale se esiste `CODEX/fatte/127.md`)

**Obiettivo:** rendere il pannello leggibile da un non programmatore: titoli chiari, ogni interruttore con nome e spiegazione in una riga, stati vuoti/errori con riprova, nessun testo tagliato su schermo piccolo, tasti pericolosi con conferma.
**File da toccare:** `apps/gioco/lib/schermate/admin_copertine.dart` (+ test dedicato in `apps/gioco/test/`)
**Come provarla:** `cd apps/gioco && flutter test test/admin_*`; `flutter analyze`
**Rischio:** basso (solo presentazione; non cambiare le chiamate al server)
**Interruttore:** nessuno

### 128 · C · Ripasso admin: Fascia d'età
- [ ] fatta (vale se esiste `CODEX/fatte/128.md`)

**Obiettivo:** rendere il pannello leggibile da un non programmatore: titoli chiari, ogni interruttore con nome e spiegazione in una riga, stati vuoti/errori con riprova, nessun testo tagliato su schermo piccolo, tasti pericolosi con conferma.
**File da toccare:** `apps/gioco/lib/schermate/admin_eta.dart` (+ test dedicato in `apps/gioco/test/`)
**Come provarla:** `cd apps/gioco && flutter test test/admin_*`; `flutter analyze`
**Rischio:** basso (solo presentazione; non cambiare le chiamate al server)
**Interruttore:** nessuno

### 129 · C · Ripasso admin: Revisione enigmi
- [ ] fatta (vale se esiste `CODEX/fatte/129.md`)

**Obiettivo:** rendere il pannello leggibile da un non programmatore: titoli chiari, ogni interruttore con nome e spiegazione in una riga, stati vuoti/errori con riprova, nessun testo tagliato su schermo piccolo, tasti pericolosi con conferma.
**File da toccare:** `apps/gioco/lib/schermate/admin_revisione.dart` (+ test dedicato in `apps/gioco/test/`)
**Come provarla:** `cd apps/gioco && flutter test test/admin_*`; `flutter analyze`
**Rischio:** basso (solo presentazione; non cambiare le chiamate al server)
**Interruttore:** nessuno

### 130 · C · Ripasso admin: Studio premi (pannello grande: una PR per sezione)
- [ ] fatta (vale se esiste `CODEX/fatte/130.md`)

**Obiettivo:** rendere il pannello leggibile da un non programmatore: titoli chiari, ogni interruttore con nome e spiegazione in una riga, stati vuoti/errori con riprova, nessun testo tagliato su schermo piccolo, tasti pericolosi con conferma.
**File da toccare:** `apps/gioco/lib/schermate/admin_studio.dart` (+ test dedicato in `apps/gioco/test/`)
**Come provarla:** `cd apps/gioco && flutter test test/admin_*`; `flutter analyze`
**Rischio:** basso (solo presentazione; non cambiare le chiamate al server)
**Interruttore:** nessuno

### 131 · C · Pulizia Dart: lib/servizi/dati.dart (1813 righe): estrarre i blocchi affinità, pubblicità e daily in file propri
- [ ] fatta (vale se esiste `CODEX/fatte/131.md`)

**Obiettivo:** lib/servizi/dati.dart (1813 righe): estrarre i blocchi affinità, pubblicità e daily in file propri. **Nessun cambio di comportamento.**
**File da toccare:** `dati.dart` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno

### 132 · C · Pulizia Dart: lib/schermate/admin.dart (5341 righe): spezzare in sezioni (una PR per sezione, max 400 righe)
- [ ] fatta (vale se esiste `CODEX/fatte/132.md`)

**Obiettivo:** lib/schermate/admin.dart (5341 righe): spezzare in sezioni (una PR per sezione, max 400 righe). **Nessun cambio di comportamento.**
**File da toccare:** `admin.dart` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno

### 133 · C · Pulizia Dart: lib/schermate/partita.dart: estrarre i widget privati più grandi in `lib/widget/partita/`
- [ ] fatta (vale se esiste `CODEX/fatte/133.md`)

**Obiettivo:** lib/schermate/partita.dart: estrarre i widget privati più grandi in `lib/widget/partita/`. **Nessun cambio di comportamento.**
**File da toccare:** `partita.dart` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno

### 134 · C · Pulizia Dart: lib/schermate/home.dart: estrarre i riquadri in `lib/widget/home/`
- [ ] fatta (vale se esiste `CODEX/fatte/134.md`)

**Obiettivo:** lib/schermate/home.dart: estrarre i riquadri in `lib/widget/home/`. **Nessun cambio di comportamento.**
**File da toccare:** `home.dart` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno

### 135 · C · Pulizia Dart: lib/schermate/modalita.dart: estrarre le carte e le righe di classifica
- [ ] fatta (vale se esiste `CODEX/fatte/135.md`)

**Obiettivo:** lib/schermate/modalita.dart: estrarre le carte e le righe di classifica. **Nessun cambio di comportamento.**
**File da toccare:** `modalita.dart` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno

### 136 · C · Pulizia Dart: lib/schermate/tornei_online.dart: estrarre `_qualificazioni` e le righe torneo
- [ ] fatta (vale se esiste `CODEX/fatte/136.md`)

**Obiettivo:** lib/schermate/tornei_online.dart: estrarre `_qualificazioni` e le righe torneo. **Nessun cambio di comportamento.**
**File da toccare:** `tornei_online.dart` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno

### 137 · C · Pulizia Dart: Blocchi `catch (_) {}` vuoti (circa 80): sostituirli con un registro minimo (`servizi/diagnostica.dart`) dove l'errore conta, lasciarli dove è voluto con un commento di una riga
- [ ] fatta (vale se esiste `CODEX/fatte/137.md`)

**Obiettivo:** Blocchi `catch (_) {}` vuoti (circa 80): sostituirli con un registro minimo (`servizi/diagnostica.dart`) dove l'errore conta, lasciarli dove è voluto con un commento di una riga. **Nessun cambio di comportamento.**
**File da toccare:** `lib/` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno

### 138 · C · Pulizia Dart: `flutter analyze`: azzerare gli avvisi esistenti, una cartella per PR
- [ ] fatta (vale se esiste `CODEX/fatte/138.md`)

**Obiettivo:** `flutter analyze`: azzerare gli avvisi esistenti, una cartella per PR. **Nessun cambio di comportamento.**
**File da toccare:** `lib/` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno

### 139 · C · Pulizia Dart: Costanti duplicate (colori, spaziature, durate): spostarle in `tema.dart` senza cambiare l'aspetto
- [ ] fatta (vale se esiste `CODEX/fatte/139.md`)

**Obiettivo:** Costanti duplicate (colori, spaziature, durate): spostarle in `tema.dart` senza cambiare l'aspetto. **Nessun cambio di comportamento.**
**File da toccare:** `tema.dart` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno

### 140 · C · Pulizia Dart: Controllo dei `Timer`/`StreamSubscription` non cancellati nei `dispose` (perdite di memoria)
- [ ] fatta (vale se esiste `CODEX/fatte/140.md`)

**Obiettivo:** Controllo dei `Timer`/`StreamSubscription` non cancellati nei `dispose` (perdite di memoria). **Nessun cambio di comportamento.**
**File da toccare:** `lib/schermate/` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno

### 141 · C · Pulizia Dart: Controllo `setState` dopo `await` senza `mounted`
- [ ] fatta (vale se esiste `CODEX/fatte/141.md`)

**Obiettivo:** Controllo `setState` dopo `await` senza `mounted`. **Nessun cambio di comportamento.**
**File da toccare:** `lib/schermate/` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno

### 142 · C · Pulizia Dart: Dipendenze in `pubspec.yaml`: elenco di quelle inutilizzate e quelle con licenza da citare nei Crediti (solo MIT/Apache/BSD/CC0/OFL)
- [ ] fatta (vale se esiste `CODEX/fatte/142.md`)

**Obiettivo:** Dipendenze in `pubspec.yaml`: elenco di quelle inutilizzate e quelle con licenza da citare nei Crediti (solo MIT/Apache/BSD/CC0/OFL). **Nessun cambio di comportamento.**
**File da toccare:** `apps/gioco/pubspec.yaml, apps/gioco/lib/schermate/crediti.dart, CREDITI.txt` (e i file nuovi creati dall'estrazione)
**Come provarla:** `cd apps/gioco && flutter analyze && flutter test` — gli stessi test verdi di prima; allega nella PR il numero di righe prima/dopo
**Rischio:** medio: file molto toccati da altri; una sola PR per file, non in parallelo con altre voci sullo stesso file
**Interruttore:** nessuno
