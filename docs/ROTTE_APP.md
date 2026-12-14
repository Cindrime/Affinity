# Rotte usate dall’app

Indice delle chiamate rintracciate in [lib](../apps/gioco/lib), compresi i nomi passati ai metodi di [Account](../apps/gioco/lib/servizi/account.dart). Per ogni percorso è riportato un punto di chiamata. I parametri dopo il punto interrogativo sono omessi. I segmenti con $ dipendono dalla richiesta.

La risposta è descritta per il dato usato dalla schermata. Per i campi esatti delle GET pubbliche vedi [contratti](CONTRATTI_PUBBLICI_5A.md). Le risposte dipendono anche da metodo, sessione e interruttori. Gli ingressi lato server sono [worker_avventure](../eco/worker_avventure.js) e [worker](../worker.js).

Sono esclusi i servizi di intelligenza artificiale e le operazioni di generazione. Le chiamate costruite a runtime possono richiedere verifiche aggiuntive.

## Contenuti e servizi

| Percorso | Chiamante Dart | Risposta | Uso |
|---|---|---|---|
| `/api/affinita/archivio` | [archivio_affinita.dart](../apps/gioco/lib/servizi/archivio_affinita.dart#L92) | Manifesto e versione | Controllo aggiornamenti delle affinità |
| `/api/affinita/archivio/$versione/$parte` | [archivio_affinita.dart](../apps/gioco/lib/servizi/archivio_affinita.dart#L135) | Parte binaria del pacchetto | Dati locali per il calcolo dei tentativi |
| `/api/affinita/disponibilita` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L756) | privata | Scelta della sorgente dei punteggi |
| `/api/affinita/riga` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1064) | Percentuali della parola | Vicinanza del tentativo |
| `/api/aspetto` | [aspetto_remoto.dart](../apps/gioco/lib/servizi/aspetto_remoto.dart#L201) | Manifesto di risorse e stili | Personalizzazione della grafica |
| `/api/aspetto/img/$impronta` | [admin_studio.dart](../apps/gioco/lib/schermate/admin_studio.dart#L325) | Immagine | Grafica aggiornata o anteprima dello studio |
| `/api/aspetto/img/$v` | [aspetto_remoto.dart](../apps/gioco/lib/servizi/aspetto_remoto.dart#L284) | Immagine | Grafica aggiornata o anteprima dello studio |
| `/api/casi` | [copertine_casi.dart](../apps/gioco/lib/servizi/copertine_casi.dart#L59) | Elenco di casi | Libri nella vetrina Detective |
| `/api/casi/img/$id/$tipo` | [copertine_casi.dart](../apps/gioco/lib/servizi/copertine_casi.dart#L29) | Immagine | Copertina o illustrazione del caso |
| `/api/caso-settimana` | [caso_settimana.dart](../apps/gioco/lib/servizi/caso_settimana.dart#L6) | caso o null | Riquadro della settimana |
| `/api/catalogo-modifiche` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1427) | Correzioni, sospensioni e ritiri | Aggiorna gli enigmi disponibili |
| `/api/categorie` | [categorie.dart](../apps/gioco/lib/servizi/categorie.dart#L57) | Tassonomia e conteggi | Categorie delle parole |
| `/api/consigli-caricamento` | [consigli.dart](../apps/gioco/lib/servizi/consigli.dart#L24) | consigli | Suggerimento durante l’attesa |
| `/api/daily` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1185) | enigma, giorno, temaSettimana | Partita del giorno |
| `/api/daily/archivio` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1263) | giorni, oggi | Calendario dei recuperi |
| `/api/daily/esito` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1301) | Conferma dell’esito | Registra la partita Daily |
| `/api/diario` | [diario.dart](../apps/gioco/lib/schermate/diario.dart#L35) | pagine, questa, lingua | Pagine del diario |
| `/api/difficolta` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1153) | Parole e livelli | Selezione della difficoltà |
| `/api/enigma-consigliato` | [enigma_consigliato.dart](../apps/gioco/lib/servizi/enigma_consigliato.dart#L5) | Stato, giorno e id se attivo | Proposta da giocare |
| `/api/enigma-proponi` | [account.dart](../apps/gioco/lib/servizi/account.dart#L265) | Esito della proposta | Conferma di invio |
| `/api/enigma-settimana` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1323) | enigma | Sfida della settimana |
| `/api/enigmi` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1700) | enigmi, totale e scartati | Catalogo giocabile |
| `/api/errore` | [diagnostica.dart](../apps/gioco/lib/servizi/diagnostica.dart#L53) | Conferma di ricezione | Diagnostica senza schermata dedicata |
| `/api/eventi` | [eventi.dart](../apps/gioco/lib/servizi/eventi.dart#L20) | eventi, versione | Calendario e controllo connessione |
| `/api/evento` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1341) | evento | Evento attivo |
| `/api/fb/eventi` | [feedback_gioco.dart](../apps/gioco/lib/servizi/feedback_gioco.dart#L50) | Conferma di ricezione | Diagnostica senza schermata dedicata |
| `/api/frase-del-giorno` | [frase_giorno.dart](../apps/gioco/lib/servizi/frase_giorno.dart#L73) | frase, lingua, giorno | Saluto della Home |
| `/api/mappa` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1722) | parole, settimana, soglia | Mappa settimanale |
| `/api/mappa/parola` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1733) | Dati della parola | Dettaglio della mappa |
| `/api/modalita-settimana` | [modalita_settimana.dart](../apps/gioco/lib/servizi/modalita_settimana.dart#L7) | Stato, modalità e testo se attiva | Modalità in evidenza |
| `/api/motore/$l/$f` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L697) | Parte binaria del pacchetto | Dati locali per il calcolo dei tentativi |
| `/api/novita` | [novita.dart](../apps/gioco/lib/servizi/novita.dart#L11) | novita | Note di aggiornamento |
| `/api/parola-settimana` | [parola_settimana.dart](../apps/gioco/lib/servizi/parola_settimana.dart#L4) | Stato e parola se attiva | Parola nell’archivio Daily |
| `/api/parole-extra` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1101) | Elenco aggiuntivo | Aggiorna il vocabolario |
| `/api/parole-sconosciute` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1125) | Esito invio | Segnala parole mancanti |
| `/api/promemoria-ospite` | [promemoria_ospite.dart](../apps/gioco/lib/servizi/promemoria_ospite.dart#L23) | promemoria o null | Invito a salvare i progressi |
| `/api/pubblicita` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L778) | Regole attive | Disponibilità delle opzioni pubblicitarie |
| `/api/uso` | [diagnostica.dart](../apps/gioco/lib/servizi/diagnostica.dart#L74) | Conferma di ricezione | Diagnostica senza schermata dedicata |
| `/api/versione` | [diagnostica.dart](../apps/gioco/lib/servizi/diagnostica.dart#L87) | versione | Controllo versione |
| `/api/versione-minima` | [aggiorna_app.dart](../apps/gioco/lib/schermate/aggiorna_app.dart#L16) | aggiorna, minima, testi, attivo, version | Avviso di aggiornamento |

## Account e gioco

| Percorso | Chiamante Dart | Risposta | Uso |
|---|---|---|---|
| `/api/acc/acquisto-verifica` | [acquisti_plus.dart](../apps/gioco/lib/servizi/acquisti_plus.dart#L222) | Esito e diritti | Stato acquisto o abbonamento |
| `/api/acc/affinita-tentativo` | [partita.dart](../apps/gioco/lib/schermate/partita.dart#L414) | Esito del tentativo | Indicatore di vicinanza |
| `/api/acc/amici` | [amici.dart](../apps/gioco/lib/schermate/amici.dart#L104) | Amici e codice personale | Elenco Amici |
| `/api/acc/amico-aggiungi` | [amici.dart](../apps/gioco/lib/schermate/amici.dart#L134) | Esito modifica | Aggiorna elenco amici |
| `/api/acc/amico-togli` | [account.dart](../apps/gioco/lib/servizi/account.dart#L678) | Esito modifica | Aggiorna elenco amici |
| `/api/acc/apple` | [account.dart](../apps/gioco/lib/servizi/account.dart#L403) | Sessione e profilo | Accesso al gioco |
| `/api/acc/attivita-amici` | [sociale.dart](../apps/gioco/lib/schermate/sociale.dart#L207) | Attività recenti | Bacheca degli amici |
| `/api/acc/catena-amici` | [minigiochi.dart](../apps/gioco/lib/schermate/minigiochi.dart#L908) | Dati dei partecipanti | Confronto con gli amici |
| `/api/acc/classifica` | [online.dart](../apps/gioco/lib/schermate/online.dart#L54) | Posizioni e punteggi | Classifica |
| `/api/acc/club` | [club.dart](../apps/gioco/lib/schermate/club.dart#L104) | Dati del club | Membri e attività |
| `/api/acc/club-accetta` | [club.dart](../apps/gioco/lib/schermate/club.dart#L679) | Esito adesione o invito | Accesso e richieste del club |
| `/api/acc/club-cassa` | [club.dart](../apps/gioco/lib/schermate/club.dart#L842) | Esito operazione | Cassa e acquisti del club |
| `/api/acc/club-cedi` | [club.dart](../apps/gioco/lib/schermate/club.dart#L346) | Esito modifica | Ruoli, membri e impostazioni |
| `/api/acc/club-cerca` | [club.dart](../apps/gioco/lib/schermate/club.dart#L918) | Risultati | Club disponibili |
| `/api/acc/club-chiedi` | [club.dart](../apps/gioco/lib/schermate/club.dart#L721) | Esito adesione o invito | Accesso e richieste del club |
| `/api/acc/club-crea` | [club.dart](../apps/gioco/lib/schermate/club.dart#L972) | Esito adesione o invito | Accesso e richieste del club |
| `/api/acc/club-dona` | [club.dart](../apps/gioco/lib/schermate/club.dart#L729) | Esito operazione | Cassa e acquisti del club |
| `/api/acc/club-enigma` | [club.dart](../apps/gioco/lib/schermate/club.dart#L166) | Esito enigma | Indovinelli tra membri |
| `/api/acc/club-entra` | [club.dart](../apps/gioco/lib/schermate/club.dart#L886) | Esito adesione o invito | Accesso e richieste del club |
| `/api/acc/club-esci` | [club.dart](../apps/gioco/lib/schermate/club.dart#L705) | Esito adesione o invito | Accesso e richieste del club |
| `/api/acc/club-espelli` | [club.dart](../apps/gioco/lib/schermate/club.dart#L348) | Esito modifica | Ruoli, membri e impostazioni |
| `/api/acc/club-fusione` | [club.dart](../apps/gioco/lib/schermate/club.dart#L855) | Esito proposta | Fusione fra club |
| `/api/acc/club-fusione-rispondi` | [club.dart](../apps/gioco/lib/schermate/club.dart#L848) | Esito proposta | Fusione fra club |
| `/api/acc/club-guerra-cerca` | [club.dart](../apps/gioco/lib/schermate/club.dart#L511) | Esito confronto o selezione | Sfida tra club |
| `/api/acc/club-guerra-esito` | [club.dart](../apps/gioco/lib/schermate/club.dart#L185) | Esito confronto o selezione | Sfida tra club |
| `/api/acc/club-indovinello-crea` | [club.dart](../apps/gioco/lib/schermate/club.dart#L236) | Esito enigma | Indovinelli tra membri |
| `/api/acc/club-indovinello-prova` | [club.dart](../apps/gioco/lib/schermate/club.dart#L246) | Esito enigma | Indovinelli tra membri |
| `/api/acc/club-invita` | [club.dart](../apps/gioco/lib/schermate/club.dart#L687) | Esito adesione o invito | Accesso e richieste del club |
| `/api/acc/club-inviti-rifiuta` | [club.dart](../apps/gioco/lib/schermate/club.dart#L934) | Esito adesione o invito | Accesso e richieste del club |
| `/api/acc/club-modifica` | [club.dart](../apps/gioco/lib/schermate/club.dart#L302) | Esito modifica | Ruoli, membri e impostazioni |
| `/api/acc/club-negozio` | [club.dart](../apps/gioco/lib/schermate/club.dart#L799) | Esito operazione | Cassa e acquisti del club |
| `/api/acc/club-rifiuta` | [club.dart](../apps/gioco/lib/schermate/club.dart#L680) | Esito adesione o invito | Accesso e richieste del club |
| `/api/acc/club-rivale` | [club.dart](../apps/gioco/lib/schermate/club.dart#L608) | Esito confronto o selezione | Sfida tra club |
| `/api/acc/club-stanza` | [stanze.dart](../apps/gioco/lib/schermate/stanze.dart#L94) | Dati stanza | Partita del club |
| `/api/acc/club-vice` | [club.dart](../apps/gioco/lib/schermate/club.dart#L344) | Esito modifica | Ruoli, membri e impostazioni |
| `/api/acc/collezione-mondiale` | [bacheca.dart](../apps/gioco/lib/schermate/bacheca.dart#L267) | Collezione | Progressi mondiali |
| `/api/acc/duello-annulla` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L423) | Conferma | Chiude attesa o invito |
| `/api/acc/duello-cerca` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L463) | Dati del duello o stato di attesa | Abbinamento e accesso |
| `/api/acc/duello-classica-cerca` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L463) | Dati del duello o stato di attesa | Abbinamento e accesso |
| `/api/acc/duello-crea` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L506) | Dati del duello o stato di attesa | Abbinamento e accesso |
| `/api/acc/duello-entra` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L582) | Dati del duello o stato di attesa | Abbinamento e accesso |
| `/api/acc/duello-invita` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L532) | Dati del duello o stato di attesa | Abbinamento e accesso |
| `/api/acc/duello-inviti` | [home.dart](../apps/gioco/lib/schermate/home.dart#L244) | Inviti ricevuti | Proposte di duello |
| `/api/acc/duello-mossa` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L619) | Situazione aggiornata | Turno ed esito del duello |
| `/api/acc/duello-rifiuta` | [home.dart](../apps/gioco/lib/schermate/home.dart#L268) | Conferma | Chiude attesa o invito |
| `/api/acc/duello-rivincita` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L532) | Dati del duello o stato di attesa | Abbinamento e accesso |
| `/api/acc/duello-stato` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L486) | Situazione aggiornata | Turno ed esito del duello |
| `/api/acc/economia-avvia` | [account.dart](../apps/gioco/lib/servizi/account.dart#L103) | Saldo o esito registrazione | Sincronizza monete e progressi |
| `/api/acc/elimina-account` | [account.dart](../apps/gioco/lib/servizi/account.dart#L612) | Conferma | Chiusura account o sessione |
| `/api/acc/email-codice` | [account.dart](../apps/gioco/lib/servizi/account.dart#L231) | Stato della verifica | Conferma indirizzo |
| `/api/acc/email-conferma` | [account.dart](../apps/gioco/lib/servizi/account.dart#L238) | Stato della verifica | Conferma indirizzo |
| `/api/acc/email-stato` | [account.dart](../apps/gioco/lib/servizi/account.dart#L249) | Stato della verifica | Conferma indirizzo |
| `/api/acc/entra` | [account.dart](../apps/gioco/lib/servizi/account.dart#L354) | Sessione e profilo | Accesso al gioco |
| `/api/acc/esci` | [account.dart](../apps/gioco/lib/servizi/account.dart#L593) | Conferma | Chiusura account o sessione |
| `/api/acc/espansione-acquista` | [espansioni.dart](../apps/gioco/lib/schermate/espansioni.dart#L219) | Esito acquisto o avanzamento | Accesso alle tappe |
| `/api/acc/espansione-tappa` | [avventura_espansione.dart](../apps/gioco/lib/schermate/avventura_espansione.dart#L158) | Esito acquisto o avanzamento | Accesso alle tappe |
| `/api/acc/espansioni` | [avventura_espansione.dart](../apps/gioco/lib/schermate/avventura_espansione.dart#L86) | Catalogo pacchetti | Espansioni disponibili |
| `/api/acc/esporta-dati` | [dati_account.dart](../apps/gioco/lib/servizi/dati_account.dart#L156) | Profilo, badge e storico | Esportazione dei dati personali |
| `/api/acc/eta` | [eta.dart](../apps/gioco/lib/servizi/eta.dart#L152) | Esito salvataggio | Preferenze per età |
| `/api/acc/finale-iscriviti` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L250) | Iscrizione e saldo | Accesso al circuito |
| `/api/acc/forziere-apri` | [minigiochi.dart](../apps/gioco/lib/schermate/minigiochi.dart#L763) | Premio e saldo | Ricompensa ottenuta |
| `/api/acc/giocatore-blocca` | [amici.dart](../apps/gioco/lib/schermate/amici.dart#L218) | Conferma | Moderazione giocatore |
| `/api/acc/giocatore-segnala` | [amici.dart](../apps/gioco/lib/schermate/amici.dart#L201) | Conferma | Moderazione giocatore |
| `/api/acc/google` | [account.dart](../apps/gioco/lib/servizi/account.dart#L406) | Sessione e profilo | Accesso al gioco |
| `/api/acc/inviti` | [amici.dart](../apps/gioco/lib/schermate/amici.dart#L104) | Codice e inviti | Invita amici |
| `/api/acc/io` | [account.dart](../apps/gioco/lib/servizi/account.dart#L488) | Profilo o esito | Dati dell’account |
| `/api/acc/lampo-amici` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L112) | Dati dei partecipanti | Confronto con gli amici |
| `/api/acc/lega` | [lega.dart](../apps/gioco/lib/schermate/lega.dart#L37) | Stato o risultato | Progressione in lega |
| `/api/acc/lega-partita` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L1763) | Stato o risultato | Progressione in lega |
| `/api/acc/movimento` | [account.dart](../apps/gioco/lib/servizi/account.dart#L127) | Saldo o esito registrazione | Sincronizza monete e progressi |
| `/api/acc/nick` | [account.dart](../apps/gioco/lib/servizi/account.dart#L329) | libero e motivo eventuale | Disponibilità del nome |
| `/api/acc/parere` | [parere.dart](../apps/gioco/lib/servizi/parere.dart#L79) | Conferma o errore | Esito invio all’assistenza |
| `/api/acc/partita-esito` | [account.dart](../apps/gioco/lib/servizi/account.dart#L133) | Saldo o esito registrazione | Sincronizza monete e progressi |
| `/api/acc/percorso` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L854) | Stato percorso | Tappe di Solo |
| `/api/acc/plus-acquista` | [negozio.dart](../apps/gioco/lib/schermate/negozio.dart#L65) | Esito e diritti | Stato acquisto o abbonamento |
| `/api/acc/posta-cancellate` | [account.dart](../apps/gioco/lib/servizi/account.dart#L518) | Conferma | Sincronizza messaggi eliminati |
| `/api/acc/preferenze-notifiche` | [notifiche.dart](../apps/gioco/lib/servizi/notifiche.dart#L270) | Esito registrazione | Impostazioni notifiche |
| `/api/acc/premio-circuito` | [dati.dart](../apps/gioco/lib/servizi/dati.dart#L792) | Premio | Ricompensa del circuito |
| `/api/acc/prodotti` | [acquisti_plus.dart](../apps/gioco/lib/servizi/acquisti_plus.dart#L59) | Catalogo | Offerte disponibili |
| `/api/acc/profilo` | [account.dart](../apps/gioco/lib/servizi/account.dart#L581) | Profilo o esito | Dati dell’account |
| `/api/acc/profilo-pubblico` | [profilo.dart](../apps/gioco/lib/schermate/profilo.dart#L55) | Profilo visibile | Scheda del giocatore |
| `/api/acc/proposta-ritira` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L1264) | Esito o elenco | Proposte personali |
| `/api/acc/proposte` | [modalita.dart](../apps/gioco/lib/schermate/modalita.dart#L1255) | Esito o elenco | Proposte personali |
| `/api/acc/pubblicita-stato` | [acquisti_plus.dart](../apps/gioco/lib/servizi/acquisti_plus.dart#L53) | Stato | Opzioni del negozio |
| `/api/acc/push-token` | [fine.dart](../apps/gioco/lib/schermate/fine.dart#L94) | Esito registrazione | Impostazioni notifiche |
| `/api/acc/qualificazione-iscriviti` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L301) | Iscrizione e saldo | Accesso al circuito |
| `/api/acc/recupera` | [account.dart](../apps/gioco/lib/servizi/account.dart#L214) | Esito procedura | Recupero account |
| `/api/acc/regala-monete` | [sociale.dart](../apps/gioco/lib/schermate/sociale.dart#L89) | Esito regalo | Invio monete |
| `/api/acc/regali` | [account.dart](../apps/gioco/lib/servizi/account.dart#L532) | Elenco o conferma | Ritiro nella Posta |
| `/api/acc/regali-ok` | [account.dart](../apps/gioco/lib/servizi/account.dart#L549) | Elenco o conferma | Ritiro nella Posta |
| `/api/acc/registra` | [account.dart](../apps/gioco/lib/servizi/account.dart#L338) | Sessione e profilo | Accesso al gioco |
| `/api/acc/reimposta` | [account.dart](../apps/gioco/lib/servizi/account.dart#L218) | Esito procedura | Recupero account |
| `/api/acc/rivali-calibra` | [rivali.dart](../apps/gioco/lib/schermate/rivali.dart#L244) | Elenco e parametri | Rivali del circuito |
| `/api/acc/rivali-circuito` | [rivali.dart](../apps/gioco/lib/schermate/rivali.dart#L41) | Elenco e parametri | Rivali del circuito |
| `/api/acc/ruota-gira` | [ruota.dart](../apps/gioco/lib/schermate/ruota.dart#L145) | Premio e saldo | Ricompensa ottenuta |
| `/api/acc/salva` | [account.dart](../apps/gioco/lib/servizi/account.dart#L568) | Conferma sincronizzazione | Salvataggio progressi |
| `/api/acc/segnala-problema` | [partita.dart](../apps/gioco/lib/schermate/partita.dart#L636) | Conferma o errore | Esito invio all’assistenza |
| `/api/acc/serale` | [torneo_serale.dart](../apps/gioco/lib/schermate/torneo_serale.dart#L38) | Stato ed esito | Torneo serale |
| `/api/acc/serale-esito` | [torneo_serale.dart](../apps/gioco/lib/schermate/torneo_serale.dart#L69) | Stato ed esito | Torneo serale |
| `/api/acc/sfida-crea` | [amici.dart](../apps/gioco/lib/schermate/amici.dart#L258) | Sfida o elenco | Sfide con amici |
| `/api/acc/sfida-esito` | [amici.dart](../apps/gioco/lib/schermate/amici.dart#L302) | Sfida o elenco | Sfide con amici |
| `/api/acc/sfida-reagisci` | [account.dart](../apps/gioco/lib/servizi/account.dart#L742) | Esito o reazioni | Risposte alle sfide |
| `/api/acc/sfida-reazioni` | [account.dart](../apps/gioco/lib/servizi/account.dart#L724) | Esito o reazioni | Risposte alle sfide |
| `/api/acc/sfide` | [amici.dart](../apps/gioco/lib/schermate/amici.dart#L104) | Sfida o elenco | Sfide con amici |
| `/api/acc/stanza-avvia` | [stanze.dart](../apps/gioco/lib/schermate/stanze.dart#L272) | Stanza o esito | Accesso, partecipanti e partita di gruppo |
| `/api/acc/stanza-crea` | [stanze.dart](../apps/gioco/lib/schermate/stanze.dart#L87) | Stanza o esito | Accesso, partecipanti e partita di gruppo |
| `/api/acc/stanza-entra` | [stanze.dart](../apps/gioco/lib/schermate/stanze.dart#L104) | Stanza o esito | Accesso, partecipanti e partita di gruppo |
| `/api/acc/stanza-esci` | [stanze.dart](../apps/gioco/lib/schermate/stanze.dart#L56) | Stanza o esito | Accesso, partecipanti e partita di gruppo |
| `/api/acc/stanza-mossa` | [stanze.dart](../apps/gioco/lib/schermate/stanze.dart#L132) | Stanza o esito | Accesso, partecipanti e partita di gruppo |
| `/api/acc/stanza-stato` | [stanze.dart](../apps/gioco/lib/schermate/stanze.dart#L62) | Stanza o esito | Accesso, partecipanti e partita di gruppo |
| `/api/acc/stati-profilo` | [account.dart](../apps/gioco/lib/servizi/account.dart#L693) | Frasi per lingua | Selettore dello stato del profilo |
| `/api/acc/tornei` | [home.dart](../apps/gioco/lib/schermate/home.dart#L349) | Elenco o dettaglio | Calendario e torneo scelto |
| `/api/acc/torneo` | [online.dart](../apps/gioco/lib/schermate/online.dart#L217) | Elenco o dettaglio | Calendario e torneo scelto |
| `/api/acc/torneo-annulla` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L374) | Esito operazione | Gestione e iscrizioni |
| `/api/acc/torneo-crea` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L222) | Esito operazione | Gestione e iscrizioni |
| `/api/acc/torneo-esci` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L748) | Esito operazione | Gestione e iscrizioni |
| `/api/acc/torneo-esito` | [online.dart](../apps/gioco/lib/schermate/online.dart#L239) | Stato o risultato | Partita e osservazione |
| `/api/acc/torneo-mossa` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L714) | Stato o risultato | Partita e osservazione |
| `/api/acc/torneo-nascondi` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L394) | Esito operazione | Gestione e iscrizioni |
| `/api/acc/torneo-preventivo` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L193) | Costo previsto | Conferma della quota |
| `/api/acc/torneo-preventivo-iscrizione` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L343) | Costo previsto | Conferma della quota |
| `/api/acc/torneo-spettatore` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L1420) | Stato o risultato | Partita e osservazione |
| `/api/acc/torneo-stato` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L674) | Stato o risultato | Partita e osservazione |
| `/api/acc/torneo-unisciti` | [tornei_online.dart](../apps/gioco/lib/schermate/tornei_online.dart#L366) | Esito operazione | Gestione e iscrizioni |

## Pannello

| Percorso | Chiamante Dart | Risposta | Uso |
|---|---|---|---|
| `/api/gestione/affinita-anteprima` | [revisione_cieca.dart](../apps/gioco/lib/schermate/revisione_cieca.dart#L32) | Percentuali | Anteprima nel pannello |
| `/api/gestione/aspetto` | [admin_aspetto.dart](../apps/gioco/lib/schermate/admin_aspetto.dart#L637) | Configurazione e risorse | Gestione grafica e studio |
| `/api/gestione/aspetto-approva` | [admin_aspetto.dart](../apps/gioco/lib/schermate/admin_aspetto.dart#L306) | Esito modifica | Aggiorna la selezione grafica |
| `/api/gestione/aspetto-regola` | [admin_aspetto.dart](../apps/gioco/lib/schermate/admin_aspetto.dart#L726) | Esito modifica | Aggiorna la selezione grafica |
| `/api/gestione/aspetto-ripristina` | [admin_aspetto.dart](../apps/gioco/lib/schermate/admin_aspetto.dart#L317) | Esito modifica | Aggiorna la selezione grafica |
| `/api/gestione/avventura-anteprima` | [progetto_avventura.dart](../apps/gioco/lib/schermate/progetto_avventura.dart#L325) | Contenuto del pacchetto | Verifica prima della pubblicazione |
| `/api/gestione/avventura-enigma-modifica` | [progetto_avventura.dart](../apps/gioco/lib/schermate/progetto_avventura.dart#L337) | Esito importazione o modifica | Aggiorna progetto avventura |
| `/api/gestione/avventura-importa` | [progetto_avventura.dart](../apps/gioco/lib/schermate/progetto_avventura.dart#L205) | Esito importazione o modifica | Aggiorna progetto avventura |
| `/api/gestione/backup-elenco` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L3556) | Elenco o conferma | Stato delle copie |
| `/api/gestione/backup-ora` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L3572) | Elenco o conferma | Stato delle copie |
| `/api/gestione/blocca` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2264) | Conferma o stato | Gestione profilo selezionato |
| `/api/gestione/casi` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4784) | Elenco o dettaglio | Revisione dei casi |
| `/api/gestione/casi-copertine` | [admin_copertine.dart](../apps/gioco/lib/schermate/admin_copertine.dart#L54) | Esito intervento | Aggiorna copertina o segnalazione |
| `/api/gestione/caso` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4856) | Elenco o dettaglio | Revisione dei casi |
| `/api/gestione/caso-img` | [admin_copertine.dart](../apps/gioco/lib/schermate/admin_copertine.dart#L74) | Immagine | Anteprima copertina |
| `/api/gestione/caso-segnala` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4923) | Esito intervento | Aggiorna copertina o segnalazione |
| `/api/gestione/catalogo` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L1430) | Voci e conteggi | Inventario |
| `/api/gestione/catalogo-ripartisci` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L612) | Esito intervento | Aggiornamento del catalogo |
| `/api/gestione/catalogo-segnala` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L1483) | Esito intervento | Aggiornamento del catalogo |
| `/api/gestione/categorie-esito` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4449) | Esito o proposte | Revisione categorie |
| `/api/gestione/categorie-proposte` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4438) | Esito o proposte | Revisione categorie |
| `/api/gestione/codice-password` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2272) | Conferma o stato | Gestione profilo selezionato |
| `/api/gestione/cruscotto` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L3259) | Indicatori e conteggi | Riepilogo di attività |
| `/api/gestione/elimina` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L1509) | Dati o esito modifica | Revisione enigmi |
| `/api/gestione/elimina-account` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2424) | Conferma o stato | Gestione profilo selezionato |
| `/api/gestione/email-conferma` | [pannello_conferma_email.dart](../apps/gioco/lib/widget/pannello_conferma_email.dart#L45) | Conferma o stato | Gestione profilo selezionato |
| `/api/gestione/enigma` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L1552) | Dati o esito modifica | Revisione enigmi |
| `/api/gestione/enigmi` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L799) | Dati o esito modifica | Revisione enigmi |
| `/api/gestione/enigmi-approva-verdi` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L1065) | Dati o esito modifica | Revisione enigmi |
| `/api/gestione/errori` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4156) | Elenco | Assistenza e diagnostica |
| `/api/gestione/espansione-crea` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4729) | Esito operazione | Modifica e distribuzione pacchetti |
| `/api/gestione/espansione-modifica` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L543) | Esito operazione | Modifica e distribuzione pacchetti |
| `/api/gestione/espansione-pubblica` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L557) | Esito operazione | Modifica e distribuzione pacchetti |
| `/api/gestione/espansione-ritira` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L559) | Esito operazione | Modifica e distribuzione pacchetti |
| `/api/gestione/espansioni` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L393) | Elenco o configurazione | Gestione espansioni |
| `/api/gestione/espansioni-auto` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L627) | Elenco o configurazione | Gestione espansioni |
| `/api/gestione/espansioni-pubblica-da-sola` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L635) | Elenco o configurazione | Gestione espansioni |
| `/api/gestione/evento` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2571) | Configurazione ed esito | Calendario eventi |
| `/api/gestione/export` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2519) | Dati esportati | Esportazione dal pannello |
| `/api/gestione/imbuto` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4156) | Indicatori e conteggi | Riepilogo di attività |
| `/api/gestione/indizio-alternative` | [admin_revisione.dart](../apps/gioco/lib/schermate/admin_revisione.dart#L209) | Alternative o esito | Revisione di un indizio |
| `/api/gestione/indizio-sostituisci` | [admin_revisione.dart](../apps/gioco/lib/schermate/admin_revisione.dart#L224) | Alternative o esito | Revisione di un indizio |
| `/api/gestione/interruttori` | [admin_interruttori.dart](../apps/gioco/lib/schermate/admin_interruttori.dart#L54) | Elenco e stato | Controlli delle funzioni |
| `/api/gestione/numerini` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L115) | Indicatori e conteggi | Riepilogo di attività |
| `/api/gestione/pagella` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L3411) | Valutazioni | Qualità degli enigmi |
| `/api/gestione/pareri` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L3863) | Elenco | Assistenza e diagnostica |
| `/api/gestione/parola-esito` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4564) | Elenco o esito | Revisione del vocabolario |
| `/api/gestione/parole-sconosciute` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4530) | Elenco o esito | Revisione del vocabolario |
| `/api/gestione/pausa-enigmi` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L774) | Stato operativo | Indicatore di pausa |
| `/api/gestione/pausa-enigmi-stato` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L763) | Stato operativo | Indicatore di pausa |
| `/api/gestione/portata` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L5163) | Conteggi | Destinatari potenziali |
| `/api/gestione/problemi` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4156) | Elenco | Assistenza e diagnostica |
| `/api/gestione/programmati` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2559) | Configurazione ed esito | Calendario eventi |
| `/api/gestione/pubblicita` | [pannello_pubblicita.dart](../apps/gioco/lib/widget/pannello_pubblicita.dart#L39) | Regole | Impostazioni pubblicità |
| `/api/gestione/push` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L3705) | Esito o testi | Composizione notifiche |
| `/api/gestione/push-traduci` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L3739) | Esito o testi | Composizione notifiche |
| `/api/gestione/regalo` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2488) | Esito | Conferma assegnazione |
| `/api/gestione/registro` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L5262) | Azioni | Cronologia del pannello |
| `/api/gestione/rifai` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L1496) | Dati o esito modifica | Revisione enigmi |
| `/api/gestione/rinomina` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2252) | Conferma o stato | Gestione profilo selezionato |
| `/api/gestione/ripristina` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L3618) | Dati o esito modifica | Revisione enigmi |
| `/api/gestione/ruolo` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2258) | Conferma o stato | Gestione profilo selezionato |
| `/api/gestione/segnala` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L1123) | Dati o esito modifica | Revisione enigmi |
| `/api/gestione/segnalazione-chiudi` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2984) | Esito | Chiusura segnalazione |
| `/api/gestione/segnalazioni` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2961) | Elenco | Assistenza e diagnostica |
| `/api/gestione/studio-carica-immagine` | [admin_studio.dart](../apps/gioco/lib/schermate/admin_studio.dart#L186) | Esito salvataggio | Riepilogo risorsa o pacchetto |
| `/api/gestione/studio-elimina` | [admin_studio.dart](../apps/gioco/lib/schermate/admin_studio.dart#L551) | Esito modifica | Aggiorna la selezione grafica |
| `/api/gestione/studio-salva-bundle` | [admin_studio.dart](../apps/gioco/lib/schermate/admin_studio.dart#L531) | Esito salvataggio | Riepilogo risorsa o pacchetto |
| `/api/gestione/studio-salva-premio` | [admin_studio.dart](../apps/gioco/lib/schermate/admin_studio.dart#L531) | Esito salvataggio | Riepilogo risorsa o pacchetto |
| `/api/gestione/studio-stato` | [admin_studio.dart](../apps/gioco/lib/schermate/admin_studio.dart#L534) | Configurazione e risorse | Gestione grafica e studio |
| `/api/gestione/studio-traduci` | [admin_studio.dart](../apps/gioco/lib/schermate/admin_studio.dart#L372) | Testi | Revisione delle traduzioni |
| `/api/gestione/uso` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4156) | Indicatori e conteggi | Riepilogo di attività |
| `/api/gestione/utenti` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L2447) | Profili | Ricerca giocatori |
| `/api/gestione/versione` | [admin.dart](../apps/gioco/lib/schermate/admin.dart#L4219) | Versione o conferma | Controllo aggiornamento |
