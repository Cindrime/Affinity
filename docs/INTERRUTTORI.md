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

## Inventario corrente

La tabella riporta una riga per identificativo di [eco/interruttori.js](../eco/interruttori.js). Il predefinito è il valore dichiarato nel codice. Le impostazioni salvate e le attivazioni una tantum possono cambiare lo stato effettivo. Il [test della tabella](../test/tabella_interruttori_coda.test.mjs) controlla anche le descrizioni.

<!-- elenco-inizio -->
| ID | Sezione | Predefinito | Cosa fa |
|---|---|---|---|
| pagine-utenti | giocatori | acceso | Permette di richiedere da 1 a 200 profili per pagina nel pannello. |
| esito-detective | giocatori | acceso | Per i badge conta solo le risposte controllate sui casi approvati. |
| cache5a-daily | giocatori | acceso | Riutilizza per pochi secondi i dati condivisi. |
| cache5a-classifica | giocatori | acceso | Riutilizza per pochi secondi i dati condivisi. |
| cache5a-eventi | giocatori | acceso | Riutilizza per pochi secondi i dati condivisi. |
| reset-regole | giocatori | acceso | Permette agli amministratori di ripristinare le regole iniziali. |
| posta-daily | giocatori | acceso | Avvisa una volta al giorno chi ha saltato il Daily di ieri, senza premi. |
| filtro-nick | giocatori | acceso | Controlla i nomi interi con la lista breve scelta nel pannello. |
| retro-badge | giocatori | acceso | Abilita il pulsante per assegnare i badge già maturati, con conferma. |
| sfida-giorno | giocatori | acceso | Un anagramma con un premio in monete al giorno per giocatore. |
| frase-giorno | giocatori | acceso | Pubblica una frase al giorno a mezzanotte di Roma. |
| registro-backup | giocatori | acceso | Mostra gli ultimi 30 esiti agli amministratori e segnala ritardi oltre 36 ore. |
| rapporto-badge | giocatori | acceso | Confronta requisiti e badge assegnati senza correggerli. |
| attivi-csv | giocatori | acceso | Mostra agli admin quanti giocatori hanno disputato partite registrate negli ultimi 30 giorni, con esportazione CSV. |
| rapporto-classifiche | giocatori | acceso | Mostra agli admin gli scarti nei punti settimanali e mensili senza cambiare le classifiche. |
| velocita-rotte | giocatori | acceso | Limita le scritture per giocatore e indirizzo IP sulle rotte account e sulle altre scritture del gioco. |
| export-cataloghi | tecnico | acceso | Permette agli admin di scaricare i tredici cataloghi di base del pannello. |
| coerenza-monete | giocatori | acceso | Mostra agli amministratori le differenze tra saldo e movimenti senza correggerle. |
| funzioni.bivio | gioco | acceso | Tra i minigiochi, indovina partendo da un indizio condiviso e scegli quali piste seguire. |
| funzioni.testimone_bugiardo | gioco | acceso | Casi speciali in Detective. Ricostruisci la parola e identifica chi mente. |
| funzioni.atlante_illustrato | gioco | acceso | Disegni per tema, ricordi interattivi e incontri fra costellazioni. |
| funzioni.sfera_evolutiva | gioco | acceso | Mostra le scoperte e le figure conquistate nel vetro della Home. |
| funzioni.prologo_solo | gioco | acceso | Svela gli oggetti trovati nel percorso iniziale e apre il portale finale. |
| funzioni.vittorie_astrali | gioco | acceso | Effetti brevi legati al modo in cui si risolve un enigma. |
| funzioni.mondi_vivi | gioco | acceso | Il paesaggio cambia con le tappe e i boss di Avventura. |
| funzioni.tavolo_indagini | gioco | acceso | Collegamenti e deduzioni nelle storie Detective. |
| funzioni.musica_dinamica | gioco | acceso | Adatta il sottofondo al ritmo della partita. |
| funzioni.replay_sfide | gioco | acceso | Mostra i progressi a fine duello e i contributi di squadra. |
| funzioni.ritmo_personale | gioco | acceso | Adatta la scelta degli enigmi nelle partite individuali libere in base alle prove recenti. |
| funzioni.mira_personale | gioco | acceso | Commenti legati alle partite recenti. In italiano si può ascoltare la voce di Mira. |
| funzioni.recupero_premi | gioco | acceso | Accantona le quote delle prime soluzioni oltre il tetto e le recupera con le vittorie successive entro i limiti giornalieri. |
| funzioni.varieta_party | gioco | acceso | Nelle nuove stanze distribuisce i ruoli segreti e ricorda i testi recenti fino alla chiusura della stanza. |
| funzioni.ritmo_party | gioco | acceso | Nelle nuove serate adatta le pause ai testi e ai sorpassi. I tempi per giocare e votare restano invariati. |
| funzioni.momenti_party | gioco | acceso | Racconta i momenti più divertenti prima del podio. |
| funzioni.osservatorio_club | gioco | acceso | Mostra le scoperte accumulate insieme dal club. |
| funzioni.intesa_2v2 | gioco | acceso | Permette di creare stanze con indizi diversi per i due compagni e un suggerimento a testa per round. |
| funzioni.bluff_battaglia | gioco | acceso | Permette di creare battaglie con dichiarazione segreta, rischio e risposta finale. |
| funzioni.daily_ieri | gioco | acceso | Mostra in Archivio le piste più comuni dopo la partita. Raccoglie solo tentativi del catalogo per statistiche aggregate degli account. |
| funzioni.detective | gioco | acceso | Carta «Detective»: i gialli di Mira. |
| funzioni.avventura | gioco | acceso | Carta «Avventura»: mondi e costellazioni. |
| funzioni.categorie | gioco | acceso | Carta «Categorie» in «Altri modi di giocare». |
| funzioni.lampo | gioco | acceso | Carta «Lampo»: 90 secondi con serie e bonus. |
| funzioni.allenamento | gioco | acceso | Carta «Allenamento» sui punti deboli. |
| funzioni.enigma_settimana | gioco | acceso | Carta dell'enigma creato da un giocatore. |
| funzioni.al_contrario | gioco | acceso | Carta «Al contrario»: il giocatore dà gli indizi, Mira indovina. |
| funzioni.filo | gioco | acceso | Mostra la carta «Filo» per scoprire il tema nascosto. |
| funzioni.catena | gioco | acceso | Mostra la carta «Catena» per giocare in 60 secondi. |
| funzioni.intruso | gioco | acceso | Mostra la carta «Intruso» per trovare chi non c’entra. |
| funzioni.ponte | gioco | acceso | Mostra la carta «Ponte» per collegare due parole. |
| funzioni.ordina | gioco | acceso | Mostra la carta «Ordina» per mettere in ordine le affinità. |
| funzioni.svela | gioco | acceso | Mostra la carta «Svela» per scoprire l’immagine nascosta. |
| funzioni.mappa | gioco | acceso | Carta «Mappa» delle parole della community. |
| funzioni.raccolta | gioco | acceso | Carta «Raccolta»: stelle, temi e parole. |
| funzioni.bacheca | gioco | acceso | Carta «Bacheca»: premi e traguardi. |
| funzioni.diario | gioco | acceso | Carta «Diario di Mira». |
| promemoria-ospite | giocatori | spento | Suggerisce di creare un account alla soglia di partite prevista. |
| funzioni.primi_guidati | giocatori | acceso | Chi installa l'app gioca una prima partita facile e accompagnata. |
| traguardi-posta | giocatori | spento | Invia un messaggio senza premi a 10, 50 e 100 partite. |
| consigli-caricamento | giocatori | spento | Rende disponibili trenta consigli brevi in sei lingue. |
| limite-amici | giocatori | spento | Blocca nuove aggiunte oltre il limite senza rimuovere nessuno. |
| limite-club | giocatori | spento | Blocca nuove aggiunte oltre il limite senza rimuovere nessuno. |
| stato-profilo | giocatori | spento | Consente di scegliere una frase tra venti frasi per il profilo. |
| reazioni-sfide | giocatori | spento | Permette una sola reazione predefinita per sfida conclusa tra amici. |
| benvenuto-posta | giocatori | acceso | Alla prima apertura del gioco con account mostra un saluto nella lingua del giocatore, senza premi. |
| premi-stagione | guadagni | acceso | A fine mese monete e titoli ai primi 100 della classifica del mese (1° 1000, dal 2° al 10° 400, poi 100). Spento: il mese si chiude senza premi. |
| ritorno-push | giocatori | acceso | A chi ha dato il consenso alle notifiche e manca da 3 giorni manda al massimo una notifica ogni 3 giorni, solo di giorno nel suo fuso. |
| serie-rischio | giocatori | acceso | Dalle 20 di Roma avvisa in posta se la serie è attiva e il Daily di oggi manca. |
| premi-daily | giocatori | acceso | Chi risolve il Daily in 4, 12 o 24 giorni dello stesso mese riceve un badge in posta, una volta sola e senza monete. |
| primi.consigli | giocatori | acceso | Frasi brevi che spiegano cosa fare durante la prima partita. |
| funzioni.salvaserie | giocatori | acceso | Avviso nella Home e frase a fine Daily per non perdere la serie. |
| funzioni.esporta_dati | giocatori | acceso | Mostra in Account il tasto per scaricare e condividere i propri dati in formato JSON. |
| funzioni.rimuovi_amico | giocatori | acceso | Permette di rimuovere un amico dopo conferma, senza bloccarlo. |
| funzioni.scheda_daily | gioco | acceso | Aggiunge al risultato condiviso il link alla scheda del Daily senza mostrare la soluzione. |
| serie.notifiche | giocatori | acceso | La notifica della sera dice a che punto è la serie del giocatore. |
| funzioni.personaggi_adattivi | giocatori | acceso | Nova, Atlas, Loki, Nyx ed Echo commentano il momento del giocatore a inizio e fine partita; il giocatore sceglie il coach nel Profilo e il tono di Loki nelle Impostazioni. Spento = frasi fisse di prima. |
| conferma-email.premiValore | giocatori | spento | Chi non ha confermato l'email non riceve i premi di valore. |
| funzioni.domanda_eta | giocatori | spento | Dopo 3 partite il giocatore sceglie una volta la sua fascia d'età (serve per il tono dei coach); si cambia da Impostazioni. |
| funzioni.avviso_genitori | giocatori | spento | Chi dice di avere meno di 14 anni vede un avviso per chiedere a un genitore (non blocca nulla). |
| orari-locali | eventi | acceso | Aggiunge giorno e ora delle qualificazioni nel fuso del giocatore. |
| tornei-catalogo | eventi | acceso | Se gli enigmi che hai riservato ai tornei con monete (qualificazioni, finali, mondiale, tornei dei giocatori) non bastano, il server completa da solo con enigmi approvati del catalogo, nelle lingue degli iscritti, evitando quelli usati da poco nei tornei. Prima usa sempre i tuoi riservati. Spento = senza riservati il torneo non parte. |
| torneo-pieno | eventi | acceso | Avvia i tornei ordinari appena si riempiono. Le competizioni a orario fisso mantengono la loro data. |
| regioni | eventi | acceso | Filtra i punteggi per fascia di fuso dichiarata durante la sessione. |
| fasce | eventi | spento | Chi gioca dalle Americhe vede le qualificazioni nelle fasce Est, Ovest e Sud invece che all'ora di Roma. |
| posta-programmata | eventi | acceso | Consegna i messaggi programmati senza premi alla prima apertura della posta. |
| annuncio-giorno | eventi | spento | Non arriva al gioco: l'app non lo legge. Per i messaggi in Home usa «Avvisi in Home» (Allusive dal server). |
| eventi | eventi | spento | Mostra ai giocatori gli eventi programmati (ognuno va anche acceso nel calendario). |
| badge | eventi | spento | Il server assegna da solo i badge (podi, tornei vinti, traguardi) quando si raggiungono. |
| sfida-diretta | eventi | spento | Chi apre un link di sfida da ospite gioca subito l'enigma, senza l'introduzione. |
| archivio-stagioni | eventi | spento | Mostra i primi dieci giocatori delle stagioni concluse. |
| caso-settimana | eventi | spento | Mette in evidenza un caso Detective già approvato ogni lunedì. |
| bonus-orario | guadagni | spento | Moltiplica i premi delle partite nella finestra scelta, entro il tetto giornaliero. |
| monete.scritture | guadagni | spento | Guadagni e spese di monete registrati dal server. Spento = niente acquisti con monete, premi né regali. |
| pubblicita.guadagni | guadagni | spento | Pubblicità e acquisti in euro. Spento = tutto nascosto nell'app e rifiutato dal server. |
| pagamenti | guadagni | spento | Accetta gli acquisti dell'App Store. Funziona solo se anche «Guadagni» è acceso. |
| pubblicita.senzaPubblicita | guadagni | acceso | L'offerta si vede nel negozio (serve «Guadagni» acceso). |
| pubblicita.video | guadagni | acceso | Interruttore di tutti i video scelti dal giocatore in cambio di un premio. |
| pubblicita.premioIndizio | guadagni | acceso | Un indizio in più in partita guardando un video (mai nel Daily). |
| pubblicita.premioScudo | guadagni | acceso | Uno scudo serie al giorno guardando un video. |
| pubblicita.premioDoppioDaily | guadagni | acceso | Dopo il Daily vinto le monete raddoppiano con un video. |
| pubblicita.premioRuota | guadagni | acceso | Un giro in più della Ruota delle stelle al giorno con un video. |
| pubblicita.interstiziali | guadagni | spento | Annunci a tutto schermo rari (regole di frequenza in «Guadagni e pubblicità»). |
| pubblicita.saltaDopoVideo | guadagni | acceso | Se il giocatore ha appena visto un video con premio, il prossimo annuncio salta. |
| import-json | contenuti | acceso | Mostra nel pannello admin il tasto «Importa file JSON» per caricare enigmi e casi nella coda «Da approvare». |
| ricerca-enigmi | contenuti | acceso | Mostra nel pannello admin il tasto «Crea con ricerca»: il telefono cerca e apre le pagine, Mira sceglie da sola cosa leggere e scrive l'enigma solo con fatti trovati nelle fonti, nelle 6 lingue. Finisce nella coda «Da approvare» con le fonti. |
| traduzioni-enigmi | contenuti | acceso | Mira traduce in inglese, spagnolo, portoghese, francese e tedesco gli enigmi approvati che esistono solo in italiano (con revisora madrelingua e giocatore di prova) e le lingue che passano i controlli entrano subito nel gioco. Spento = Mira non riceve enigmi da tradurre e non può aggiungere lingue; quelle già aggiunte restano. Elenco e tasto «togli» nella pagina Traduzioni degli enigmi. |
| diario-giovedi | contenuti | acceso | Oltre alla pagina della domenica sera, il Diario di Mira ne scrive una anche il giovedì sera (dalle 18, ora italiana). Spento = una sola pagina a settimana. |
| partite-anonime | contenuti | acceso | Il server salva da solo, senza nick né id, le partite (parole provate, affinità, indizi, esito) per migliorare Mira. Dopo 24 mesi toglie il nick dalle partite originali. Si scaricano dal pannello. |
| archivio-partite | contenuti | acceso | Permette di archiviare o ripristinare con conferma le partite oltre dodici mesi. |
| espansioni.auto | contenuti | spento | Quando ci sono abbastanza enigmi il server prepara una bozza di espansione. |
| espansioni.pubblicaDaSola | contenuti | acceso | Gli album completi vanno nello Shop senza la tua pubblicazione (le avventure no). |
| funzioni.grafica_server | contenuti | acceso | Il server carica da solo, una volta, le 15 skin dei personaggi (Natale e Capodanno per tutti nei giorni della festa, Leggendaria nello Studio a 1500 monete) e le copertine dipinte dei casi del Corvo e dei due misteri. Dopo si cambiano dal pannello Studio e da «Copertine dei casi». Spento = non importa più niente (quello già caricato resta). |
| funzioni.cornici_feste | giocatori | acceso | Chi gioca una partita durante una festa (Natale, Capodanno, San Valentino, Carnevale, Pasqua, Ferragosto, Halloween) riceve la cornice della festa per sempre. Spento = non se ne danno di nuove. |
| funzioni.benvenuto_scene | giocatori | acceso | Nella prima schermata (crea account / entra / ospite) lo sfondo passa piano tra le tre scene dipinte di Allusive. Spento = lo sfondo di sempre. |
| funzioni.affinita_mira | contenuti | acceso | Le percentuali delle parole vicine alla soluzione le dà Mira, con gli stessi numeri in tutte le 6 lingue (es. albero/pino = tree/pine). Le scaricano i telefoni dal server e le usano anche i tornei. Spento = in tutte le lingue le percentuali di prima. |
| funzioni.affinita_r15 | contenuti | acceso | Usa le stime R15 salvate dal PC per la lingua e la soluzione della partita. Mira ha la precedenza. Richiede Affinità stimate. Se spento o se R15 non risponde, restano le stime precedenti. |
| funzioni.affinita_stime | contenuti | acceso | Per le parole che Mira non ha mai giudicato e per gli enigmi nuovi senza voti usa i voti calcolati in anticipo da un modello che ha imparato da Mira. Sono tabelle già pronte: usarle non costa niente. I voti di Mira vengono sempre prima. Spento = solo i voti di Mira. |
| funzioni.parole_composte | contenuti | acceso | I tentativi di più parole («libero professionista») valgono come una parola sola, con lo spazio, attaccati o con il trattino, in tutte le modalità e in 6 lingue. Spento: si riconoscono solo le soluzioni composte. |
| funzioni.tutte_le_parole | contenuti | acceso | Quando un giocatore scrive una parola che il telefono non ha, il gioco la cerca fra le parole del server (milioni, in 6 lingue) e le dà la percentuale della parola più simile. Spento = si riconoscono solo le parole del telefono e le composte. |
| funzioni.affinita_dal_server | contenuti | acceso | A ogni partita il telefono chiede al server tutti i legami di Mira per quell'enigma, anche quelli deboli che non stanno nel file scaricato. Senza rete usa il file scaricato. Spento = solo il file scaricato. |
| ospiti-online | giocatori | acceso | Chi non ha un account (telefono o sito) può giocare il duello classico online (cerca un avversario o codice di 4 cifre) e le Stanze 2v2/Battaglia col codice, con un nome da ospite (es. @ospite_1234). Niente rating, classifiche, Classificata né monete o premi sul server per gli ospiti; vede la riga «Crea un account per salvare vittorie e classifica». Spento = per giocare online serve di nuovo l'account. |
| funzioni.pc_senza_percorso | giocatori | acceso | Chi gioca dal sito su un computer (Windows, Mac, Linux; es. streamer) può giocare subito a tutte le modalità, senza finire prima i dieci enigmi di Solo. L'app iPhone e il sito aperto da telefono o tablet restano col percorso. Spento = anche dal PC servono i dieci enigmi di Solo. |
| funzioni.party_tv | gioco | acceso | Il sito cindrime.eu/party: la TV (o un PC) fa da tabellone e gli amici giocano dal telefono col QR, dal browser, senza app né account. Round e testi delle serate da party/formati.json. Spento = non si possono creare serate nuove (quelle già aperte finiscono). |
| funzioni.party_palco | gioco | acceso | Mira 3D, battute registrate e album Celestial nelle nuove sale. Spento mantiene il tabellone e la regia testuale. |
| funzioni.party_asta | gioco | acceso | Due squadre, da 4 a 10 persone. I capitani offrono sempre meno parole per far indovinare il segreto. Spento = serata nascosta nelle nuove sale, le partite già aperte continuano. |
| funzioni.pc_largo | giocatori | acceso | Chi gioca dal sito su un computer (Windows, Mac, Linux; es. streamer) con la finestra larga vede il gioco a tutto schermo: sfondo del tema dappertutto, tutto un po' più grande sugli schermi grandi, Home a due colonne con il menu in alto (niente barra da telefono), le altre schermate in una colonna centrale. L'app iPhone e il sito da telefono o tablet non cambiano. Spento = anche dal PC la colonna stretta da telefono di prima. |
| enigmi-lingue | contenuti | acceso | Ogni enigma approvato compare solo nelle lingue che ha: se c'è in 4 lingue, si gioca in quelle 4. Vale anche online: duelli, 2v2, battaglie, sfide e tornei scelgono enigmi che ci sono nelle lingue di chi sta giocando. Il Daily, la Serale e il Weekend li giocano tutti insieme e restano con quelli in 6 lingue. Spento = nelle partite tra più giocatori solo gli enigmi completi in tutte e 6 le lingue, come prima. |
| difficolta-giocatori | contenuti | acceso | Dopo 30 partite la difficoltà di un enigma si aggiorna da sola guardando i giocatori veri: quanti lo indovinano, con quanti indizi, errori, rinunce, tempo e voti. Prima vale quella data dal solutore di Mira. Spento = resta sempre la difficoltà di partenza. |
| duelli-vari | contenuti | acceso | Nei duelli 1v1 il server ricorda gli enigmi già usciti a ogni giocatore e ne sceglie uno nuovo per tutti e due. Finiti i nuovi, tornano solo quelli giocati da più tempo. Spento = vale l'enigma proposto dal telefono di chi apre la ricerca, come prima. |
| funzioni.classica_varia | contenuti | acceso | La Classica pesca anche da tutti gli enigmi approvati nella lingua di chi gioca (non solo dai 100 fissi), non ripropone quelli giocati di recente e fa contare poco la difficoltà, così escono sempre enigmi diversi. Spento = i 100 enigmi fissi di prima. |
| funzioni.enigmi_v3 | contenuti | acceso | La produzione di enigmi di Mira sul pod usa la pipeline v3: 5 indizi con ruoli (contrasto, contesto, meccanismo, limite, chiusura), solutore cieco in ognuna delle 6 lingue (serve a dare la difficoltà: non scarta, ma se non indovina mai lo segnala in «Da approvare»). Se una regola boccia un indizio Mira riscrive solo quello; l'enigma si salva con le lingue riuscite, le altre restano fuori col motivo. Spento = pipeline v2 (scheda madre italiana con revisione per lingua). |
| funzioni.fatti_mira | contenuti | acceso | Finito un enigma, Mira lo rilegge in tutte le lingue e cerca gli indizi falsi, anche numeri e date. Quelli falsi li riscrive; se restano dubbi l'enigma arriva in «Da approvare» con l'avviso sull'indizio. Spento = nessuna seconda lettura (enigmi un po' più veloci). |
| funzioni.motivi_mira | contenuti | acceso | Quando elimini un enigma scegli il motivo con un tocco («Troppo facile», «Sbagliato», «Brutto»): prima di scrivere gli enigmi nuovi Mira rilegge gli ultimi scartati con il motivo e cerca di non ripeterli. Spento = Mira scrive senza guardare gli scarti. |
| funzioni.concetti_mira | contenuti | acceso | Per gli enigmi nuovi Mira prende la prossima parola libera dal catalogo di 15.000 concetti in 6 lingue, in ordine dal lotto 1, saltando quelle già nel gioco o in «Da approvare». Per ora usa solo le circa 2.600 fatte di una parola sola che il gioco conosce in tutte le lingue. Spento = l'elenco di prima e poi parole scelte da Mira. |
| funzioni.episodi_mira | contenuti | acceso | Mira scrive da sola sul pod episodi Detective a 6 capitoli (prompt di Andrei): un «___» per capitolo, controlli del codice e di Mira (orari coerenti, una contraddizione verificabile, lingua pulita), indizi veri e falsi, traduzione nelle 6 lingue. Arrivano nella coda «Da approvare» dei casi; si fermano con tanti casi in coda quanti dice la regola casi.tetto_coda (20). Spento = nessun episodio nuovo. |
| funzioni.aspetto_subito | contenuti | acceso | Le modifiche fatte nel pannello (regole, avvisi, pagine, ordine della Home, immagini, scritte) arrivano ai giocatori quando riaprono l'app dal multitasking e ogni 10 minuti mentre giocano (regola aspetto.minuti). Spento = arrivano solo quando l'app viene chiusa del tutto e riaperta. |
| funzioni.avvisi_home | contenuti | acceso | I riquadri creati in Aspetto › Home e avvisi compaiono in cima alla Home, nella lingua del giocatore, con il tasto che apre una parte del gioco o una pagina. Spento = nessun avviso in Home (restano salvati). |
| funzioni.pagine_server | contenuti | acceso | Le pagine fatte in Aspetto › Home e avvisi › Pagine (titoli, testi, immagini, tasti) si aprono dai tasti degli avvisi. Spento = i tasti verso le pagine non fanno nulla. |
| funzioni.risparmio_calore | contenuti | acceso | Appena l'iPhone si intiepidisce la grafica passa da sola a Eco (animazioni ferme) e la Home chiede meno spesso al server; torna normale quando il telefono si raffredda. Spento = Eco solo quando il telefono è già caldo. |
| funzioni.osservatorio_personale | contenuti | acceso | Sala personale dalla Bacheca con trofei, orbi e costellazioni. Le visite agli amici mostrano solo ritratto, grado e serie già pubblici. Richiede Collezione 3D. |
| funzioni.gesti_ritratto | contenuti | acceso | Gesti brevi dei ritratti nei duelli e nel profilo, nel rispetto delle impostazioni di movimento e risparmio. |
| funzioni.sculture_3d | contenuti | acceso | Mostra i modelli di Collezione 3D direttamente nelle schermate. Spegnilo per mantenere solo i dettagli dei singoli oggetti e la galleria interna. Con Eco o protezione termica attiva tornano le illustrazioni. |
| funzioni.collezione_3d | contenuti | acceso | Mostra le sculture decorative nel gioco. La rotazione manuale è riservata agli amministratori nella Galleria 3D della Bacheca. Se disattivata restano le illustrazioni e le regole dei premi non cambiano. |
| funzioni.animazioni_leggere | contenuti | acceso | Contro il telefono bollente: le animazioni di sfondo (cielo, orbe, cornici, video del profilo) si muovono 20 volte al secondo invece di 30 e si fermano dopo 10 secondi senza tocchi; con la grafica Eco restano ferme del tutto. I numeri si cambiano con le regole grafica.fps_ambiente e grafica.riposo_secondi. Spento = come prima (30 al secondo, ferme dopo 15 secondi). |
| funzioni.celestial | contenuti | acceso | La Home come sala dell'osservatorio, con la sfera e la scelta Classica/Classificata dorata, e il benvenuto con Mira. Spento = Home e benvenuto di prima; le altre schermate restano nel nuovo stile. |
| funzioni.musica_server | contenuti | acceso | Chi ha acceso «Musica ambient» sente i brani scaricati dal server (quelli di Natale solo fino al 6/1). Spento = la musica di prima, dentro l'app. |
| surrexi.creazioni | contenuti | spento | Enigma infinito e «Fai scrivere un caso» del Detective, visibili solo se Mira li sa fare. |
| surrexi.fuori | contenuti | spento | Acceso = i giocatori vedono «Mira è fuori servizio» e i messaggi non si consumano. |
| categorie-pareri | tecnico | spento | Permette di filtrare i pareri per idea, errore, enigma o altro. |
| novita-app | tecnico | spento | Pubblica le ultime cinque novità con la versione corrispondente. |
| allarme-errori | tecnico | spento | Avvisa nel pannello quando gli errori dell’app superano la soglia oraria. |
| errori-aggregati | tecnico | acceso | Raggruppa le segnalazioni per versione e tipo per 30 giorni. |
| bentornato | giocatori | spento | Dopo 14 giorni senza giocare manda un saluto nella lingua del giocatore, senza premi. |
| limiti-scritture | giocatori | spento | Massimo al giorno per pareri (5), segnalazioni (10), amicizie (20) e inviti ai Club (20). |
| tentativi-recupero | giocatori | spento | Dopo 5 codici sbagliati fa aspettare sempre di più prima di riprovare. |
| silenzio-notturno | giocatori | spento | Le notifiche mandate dal server partono solo tra le 8 e le 22. |
| parola-settimana | eventi | spento | Una parola diversa ogni lunedì, in sei lingue. |
| modalita-settimana | eventi | spento | Consiglia una modalità diversa ogni settimana, in sei lingue. |
| enigma-consigliato | eventi | spento | Un enigma del catalogo al giorno, senza ripetizioni per 30 giorni. |
| manutenzione | tecnico | spento | Nella finestra scelta sospende il gioco e mostra un avviso. Si accende solo quando serve. |
| versione-minima | tecnico | spento | Chiede di aggiornare a chi ha una versione più vecchia di quella scelta. Si accende solo quando serve. |
| sola-lettura | tecnico | spento | Sospende le richieste di modifica dei giocatori durante un’emergenza. |
| pagamenti.sandbox | tecnico | spento | Acquisti di prova (TestFlight, sandbox Apple). Da tenere spento quando l'app è sullo store. |
| ambiente.saghe | tecnico | acceso | Gli episodi delle saghe entrano da soli tra i casi da approvare. Si cambia su Cloudflare (SAGHE_SPENTE). |
| ambiente.condivisione | tecnico | acceso | Pagine pubbliche per condividere risultati. Acceso dal 13/12 in wrangler.jsonc (ALLUSIVE_CONDIVISIONE_ATTIVA = 1). |
<!-- elenco-fine -->

## Inventario storico del 13/12/2026

### Modalità di gioco

| Interruttore | Cosa fa | Predefinito | Prima stava in |
|---|---|---|---|
| Detective | Carta «Detective»: i gialli di Mira. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.detective` |
| Avventura | Carta «Avventura»: mondi e costellazioni. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.avventura` |
| Categorie | Carta «Categorie» in «Altri modi di giocare». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.categorie` |
| Lampo | Carta «Lampo»: 90 secondi con serie e bonus. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.lampo` |
| Allenamento | Carta «Allenamento» sui punti deboli. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.allenamento` |
| Enigma della settimana | Carta dell'enigma creato da un giocatore. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.enigma_settimana` |
| Al contrario | Carta «Al contrario»: il giocatore dà gli indizi, Mira indovina. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.al_contrario` |
| Filo | Minigioco «Filo». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.filo` |
| Catena | Minigioco «Catena». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.catena` |
| Intruso | Minigioco «Intruso». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.intruso` |
| Ponte | Minigioco «Ponte». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.ponte` |
| Ordina | Minigioco «Ordina». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.ordina` |
| Svela | Minigioco «Svela». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.svela` |
| Mappa | Carta «Mappa» delle parole della community. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.mappa` |
| Raccolta | Carta «Raccolta»: stelle, temi e parole. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.raccolta` |
| Bacheca | Carta «Bacheca»: premi e traguardi. | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.bacheca` |
| Diario di Mira | Carta «Diario di Mira». | acceso | nessuna: solo Aspetto › Regole scrivendo `funzioni.diario` |

### Nuovi giocatori e serie

| Interruttore | Cosa fa | Predefinito | Prima stava in |
|---|---|---|---|
| Prima partita guidata | Chi installa l'app gioca una prima partita facile e accompagnata. | acceso | Aspetto › Regole (regole pronte) |
| Consigli di Mira nella prima partita | Frasi brevi che spiegano cosa fare durante la prima partita. | acceso | Aspetto › Regole (regole pronte) |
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
| Importa file JSON (`import-json`) | Tasto «Importa file JSON» nelle sezioni Enigmi e Casi Detective del pannello: enigmi (6 lingue) o casi/traduzioni caricati da un file finiscono in «Da approvare», con resoconto di salvati e scartati (doppioni compresi). Spento = tasto nascosto e rotta rifiutata. | acceso | Contenuti e Mira |
| Traduzioni di Mira degli enigmi approvati (`traduzioni-enigmi`) | Mira traduce in en/es/pt/fr/de gli enigmi approvati solo in italiano (revisora madrelingua, giocatore di prova, soluzione nel vocabolario); le lingue che passano entrano subito, l'enigma resta approvato. Pagina admin web «Traduzioni degli enigmi» con «togli». Spento = niente elenco da tradurre e nessuna lingua nuova accettata (quelle già aggiunte restano). | acceso | Contenuti e Mira |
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

### Contenuti e Mira

| Interruttore | Cosa fa | Predefinito | Prima stava in |
|---|---|---|---|
| Bozze automatiche delle espansioni | Quando ci sono abbastanza enigmi il server prepara una bozza di espansione. | spento | Espansioni |
| Espansioni nello Shop da sole | Gli album completi vanno nello Shop senza la tua pubblicazione (le avventure no). | acceso | Espansioni |
| Musica dal server | Chi ha acceso «Musica ambient» sente i brani scaricati dal server (quelli di Natale solo fino al 6/1). Spento = la musica di prima, dentro l'app. | acceso | nuovo (musica dal server, eco/musica.js) |
| Creazioni di Mira | Enigma infinito e «Fai scrivere un caso» del Detective, visibili solo se Mira li sa fare. | spento | Mira |
| Mira fuori servizio | Acceso = i giocatori vedono «Mira è fuori servizio» e i messaggi non si consumano. | spento | Mira |

### Avanzate

| Interruttore | Cosa fa | Predefinito | Prima stava in |
|---|---|---|---|
| Accetta acquisti di prova | Acquisti di prova (TestFlight, sandbox Apple). Da tenere spento quando l'app è sullo store. | spento | nessuna (solo rotta del server) |
| Saghe Detective in arrivo da sole | Gli episodi delle saghe entrano da soli tra i casi da approvare. Si cambia su Cloudflare (SAGHE_SPENTE). | acceso | Cloudflare |
| Pagine di condivisione | Pagine pubbliche per condividere risultati. Si cambia su Cloudflare (ALLUSIVE_CONDIVISIONE_ATTIVA = 1). | spento | Cloudflare |

Restano fuori (non sono acceso/spento o toccano le macchine): cervello dell'IA (Mira, in «Mira»),
modi della chat e di Plus (spenta/monete/soldi, in «Mira»), Pausa/Riprendi della produzione di enigmi e casi
sulla A100 (in «Enigmi» e «Casi Detective»), regole numeriche della pubblicità e delle serie.

### Grafica nuova (13/12/2026 sera, PR «Collegare tutta la grafica nuova rimasta fuori»)

| Interruttore | Cosa fa | Predefinito | Sezione |
|---|---|---|---|
| Skin delle feste e copertine dipinte (`funzioni.grafica_server`) | Il server carica una volta le 15 skin delle feste (Natale/Capodanno per tutti nei giorni della festa, Leggendaria nello Studio) e le copertine dipinte dei casi del Corvo e dei due misteri (`eco/grafica_server.js`, immagini in `contenuti/grafica/`). | acceso | Contenuti e Mira |
| Cornici delle feste (`funzioni.cornici_feste`) | Una partita durante una festa dà la cornice di quella festa per sempre (`servizi/cornici_speciali.dart`). | acceso | Nuovi giocatori e serie |
| Scene della pagina di benvenuto (`funzioni.benvenuto_scene`) | Lo sfondo della prima schermata passa tra benvenuto_1-3. | acceso | Nuovi giocatori e serie |

## Verifica delle voci e dei collegamenti

Il pannello Flutter legge direttamente `nome` e `cosa` dalle voci del server.
Il test `test/copertura_pannello_admin.test.mjs` segnala i testi oltre 140
caratteri e fallisce se manca un nome o una spiegazione. Per verificare la
chiarezza, controlla che la frase dica cosa cambia quando si aziona la voce.

Aggiungi ogni nuova destinazione della home web alla lista nel test.
Il test apre i link effettivi con dati locali e controlla stato HTTP e formato.
Sono pagine HTML tranne i tre registri JSON di accessi, errori e regole.
