# Guida al pannello di Allusive

Accedi con il tuo account amministratore e apri **Admin** dalla [Home](../apps/gioco/lib/schermate/home.dart#L363). Scegli il gruppo, poi la voce. Le schede si aprono dentro l’app e non hanno un indirizzo web proprio. I link mostrano il punto del menu nel progetto.

Gruppo | Voce e funzione | Esempio
---|---|---
Contenuti | [Enigmi](../apps/gioco/lib/schermate/admin.dart#L259) · Approva, revisiona o scarta le proposte | Rimanda un indizio che contiene la soluzione.
Contenuti | [Catalogo](../apps/gioco/lib/schermate/admin.dart#L260) · Gestisci il catalogo pubblicato | Cerca un enigma già visibile e ricontrolla i cinque indizi.
Contenuti | [Segnalati](../apps/gioco/lib/schermate/admin.dart#L261) · Leggi e risolvi le segnalazioni | Apri una segnalazione per risposta ambigua e verifica se manca un sinonimo.
Contenuti | [Categorie](../apps/gioco/lib/schermate/admin.dart#L262) · Valuta le nuove categorie proposte | Controlla se «Fiumi italiani» è già coperta da Geografia.
Contenuti | [Parole](../apps/gioco/lib/schermate/admin.dart#L263) · Decidi le parole sconosciute | Verifica se una risposta rifiutata è una variante corretta.
Contenuti | [Casi Detective](../apps/gioco/lib/schermate/admin.dart#L264) · Approva o rimanda i gialli del Detective | Rimanda un caso se due sospettati hanno lo stesso movente e mancano altre prove.
Community | [Pareri dei giocatori](../apps/gioco/lib/schermate/admin.dart#L267) · Stelle, commenti e foto da «Invia un parere» | Apri un voto basso e leggi il commento allegato.
Community | [Giocatori e regali](../apps/gioco/lib/schermate/admin.dart#L268) · Cerca giocatori e invia regali | Prima di confermare un regalo verifica il soprannome del destinatario.
Controllo e qualità | [Pagella](../apps/gioco/lib/schermate/admin.dart#L271) · Leggi la pagella dei contenuti | Confronta i voti di due enigmi prima di rivedere quello meno chiaro.
Controllo e qualità | [Numeri](../apps/gioco/lib/schermate/admin.dart#L272) · Statistiche e uso dell’app | Confronta le partite di ieri con quelle di oggi.
Controllo e qualità | [Rivali di Allusive](../apps/gioco/lib/schermate/admin.dart#L273) · Calibra le personalità e confronta i risultati | Confronta i risultati dei rivali prima di modificare la difficoltà.
Controllo e qualità | [Diagnostica](../apps/gioco/lib/schermate/admin.dart#L274) · Notifiche, segnalazioni, errori e aggiornamenti | Dopo un aggiornamento cerca gli errori segnalati da più persone.
SURREXI e Shop | [Espansioni](../apps/gioco/lib/schermate/admin.dart#L277) · Crea, rivedi e pubblica espansioni | Controlla gli enigmi di un album completo prima della pubblicazione.
SURREXI e Shop | [SURREXI](../apps/gioco/lib/schermate/admin.dart#L278) · Stato e accessi SURREXI | Controlla gli accessi prima di concedere un pass stagionale.
SURREXI e Shop | [Guadagni e pubblicità](../apps/gioco/lib/schermate/admin.dart#L279) · Interruttore Guadagni, video con premio, annunci, «Togli pubblicità» | Verifica il comando generale prima di cercare un video con premio.
Aspetto del gioco | [Aspetto, premi e negozio](../apps/gioco/lib/schermate/admin.dart#L282) · Crea premi, skin e bundle; cambia immagini e scritte | Controlla l’anteprima di un premio e la sua disponibilità nel negozio.
Sicurezza | [Backup](../apps/gioco/lib/schermate/admin.dart#L285) · Copie di giocatori ed enigmi, ogni notte | Controlla la data dell’ultima copia prima di un ripristino.
Sicurezza | [Registro azioni](../apps/gioco/lib/schermate/admin.dart#L287) · Chi ha fatto cosa nel pannello, e quando | Cerca chi ha approvato una modifica ieri.

**Eventi** è in arrivo.

## Pagina web riservata

Apri [Account](https://cindrime.eu/api/admin) con il tuo accesso riservato. L’indirizzo pubblico da solo restituisce accesso negato. Usa il collegamento privato già in tuo possesso e non condividerlo.

- **Account e regali**. Cerca il soprannome esatto prima di assegnare un ruolo o inviare un regalo.
- **Nuovi giocatori**. Se su 20 nuovi arrivi 5 trovano la parola, vedrai il 25%. Per i ritorni considera soltanto i giorni già conclusi.
- **Link di sfida**. Distingui le anteprime social dalle visite. Il pulsante App Store parte visibile. Svuotando il campo lo nascondi. Per ripristinarlo inserisci il [link dello Store](https://apps.apple.com/app/id6844633164).

## Interruttori

Gli stati iniziali valgono prima delle personalizzazioni. Controlla sempre il valore mostrato sul tuo account.

Dove | Comando | Stato iniziale | Effetto quando è acceso
---|---|---|---
[Enigmi](../apps/gioco/lib/schermate/admin.dart#L605) | Revisione alla cieca | Acceso | Permette di provare l’enigma prima di vedere la risposta.
Enigmi | Serie | Spento | Passa in rassegna più proposte.
[Enigmi e Casi Detective](../worker.js#L1461) | Pausa, separata per i due gruppi | Spenta | Ferma la produzione di nuove proposte per il gruppo scelto.
[Espansioni](../eco/raccolta.js#L556) | Bozze automatiche | Spento | Prepara una bozza quando ci sono abbastanza enigmi riservati.
Espansioni | Pubblica da sola | Acceso | Pubblica gli album completi. Le avventure narrative richiedono conferma.
[SURREXI](../apps/gioco/lib/schermate/admin.dart#L4479) | Pass della stagione | Selezionato | Include il pass quando confermi il regalo.
[Aspetto](../apps/gioco/lib/schermate/admin_aspetto.dart#L210) | Mantieni lo stile del gioco | Acceso | Applica lo stile del gioco alla proposta.
[Studio](../apps/gioco/lib/schermate/admin_studio.dart#L585) | Anche in vendita | Acceso se c’è un prezzo | Rende acquistabile il premio.
[Studio](../apps/gioco/lib/schermate/admin_studio.dart#L1129) | Una volta sola | Spento salvo limite già pari a uno | Limita l’acquisto a uno per giocatore.
[Studio](../apps/gioco/lib/schermate/admin_studio.dart#L1297) | In vendita | Acceso per una scheda vuota o con prezzo | Mostra l’offerta nel negozio.
[Guadagni e pubblicità](../eco/pubblicita.js#L17) | Guadagni | Spento | Abilita le opzioni economiche configurate.
Guadagni e pubblicità | Video con premio | Acceso sotto il comando generale | Offre video facoltativi.
Guadagni e pubblicità | Indizio, scudo, doppio Daily, ruota | Tutti e quattro accesi | Abilita ciascun premio separatamente. L’indizio extra è escluso dal Daily.
Guadagni e pubblicità | Annunci tra partite | Spento | Consente annunci tra due partite.
Guadagni e pubblicità | Salta dopo video | Acceso | Evita l’annuncio subito dopo un video con premio.
Guadagni e pubblicità | Togli pubblicità | Acceso | Mostra l’offerta nel negozio.

