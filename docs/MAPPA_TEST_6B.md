# Mappa di main f94b6e3

414 prove superate in due esecuzioni di `npm test`. L’indice in fondo riporta un esempio per ciascuno dei 90 file, inclusi i casi generati in ciclo. La suite non misura la copertura delle righe Dart.

## Quindici scenari prioritari da dimostrare

Scenari integrati per i quali il solo esito della suite non basta. Alcuni riprendono decisioni recenti e potrebbero richiedere prima una modifica funzionale.

1. Sfida già giocata. Provare a 72 ore meno un secondo e a 72 ore, anche dopo una seconda apertura.
2. Premio tutorial dopo sfida. Completare da due dispositivi e verificare un solo accredito per account.
3. Detective. Inviare una soluzione alterata dopo la chiusura e verificare che il server rifiuti il premio.
4. Recuperi Daily. Chiedere in parallelo il decimo e l’undicesimo recupero con limite dieci. Deve riuscirne uno.
5. Limite dal pannello. Ridurlo sotto il consumo corrente e controllare che i recuperi già concessi restino validi.
6. Avviso torneo. Simulare le 20.50 di Roma con orari locali 7.59, 8.00, 21.59 e 22.00.
7. Cambio fuso dopo la pianificazione. Controllare di nuovo la fascia locale prima dell’invio.
8. Nomi. Provare nomi comuni contenenti sottostringhe vietate insieme a un insulto esplicito.
9. Finale. Interrompere la risposta dopo la scrittura e ripetere senza raddoppiare i giorni senza video.
10. Accesso. Riaprire dopo sette giorni da due dispositivi con calendario vecchio. Attendere un solo premio iniziale.
11. Archivio. Togliere la rete tra download e salvataggio. Conservare la copia valida.
12. Traduzioni. Cambiare lingua durante la richiesta del diario. Escludere risposte nella lingua precedente.
13. Prezzi. Confrontare il testo di conferma con il prezzo comunicato dallo store in ciascun mercato.
14. Lettore di schermo. Raggiungere il negozio dal saldo e verificare l’annuncio dell’azione.
15. Diagnostica. Simulare un errore email con indirizzo fittizio e verificare che resti solo il codice.

## Indice dei file

File | Prima prova riconoscibile
---|---
[accesso_admin_5b](../test/accesso_admin_5b.test.mjs) | Casi generati nel file
[accesso_apple](../test/accesso_apple.test.mjs) | token valido
[accesso_cambio_ora](../test/accesso_cambio_ora.test.mjs) | giornoPrima: giorni di calendario, anche a fine mese, anno bisestile e cambio d'ora
[admin_elimina_errori](../test/admin_elimina_errori.test.mjs) | errori: elimina uno, poi svuota tutti
[affinita_http](../test/affinita_http.test.mjs) | Affinità: richieste incomplete e metodi non ammessi vengono respinti prima di leggere gli asset
[amici_multidispositivo](../test/amici_multidispositivo.test.mjs) | Aggiunta e rimozione di un amico sono ripetibili da due sessioni
[anteprime_6b](../test/anteprime_6b.test.mjs) | Sfida · titolo e descrizione Open Graph in sei lingue
[archivio_affinita](../test/archivio_affinita.test.mjs) | Archivio affinità: CRC uguale a quello di zlib e versione nell'intestazione
[aspetto](../test/aspetto.test.mjs) | aspetto: chi non è admin non può generare né approvare
[aspetto_immagine_cache](../test/aspetto_immagine_cache.test.mjs) | Un 404 per un’immagine assente non impedisce il download successivo
[attivita_amici_http](../test/attivita_amici_http.test.mjs) | Attività amici via HTTP: ambito, ordine, limite e scadenza della sessione
[backup_giocatori](../test/backup_giocatori.test.mjs) | backup: salva anche i giocatori anche se nel modulo c'era il token di un altro ambiente
[badge6](../test/badge6.test.mjs) | spento, zero, anteprima senza modifiche e nessuna assegnazione pregressa
[calendario_6b](../test/calendario_6b.test.mjs) | Calendario · il giorno civile può durare 23 o 25 ore
[carico_daily_5a](../test/carico_daily_5a.test.mjs) | Daily locale, quattro gruppi da cinque ospiti e ripetizioni
[casi_lingue](../test/casi_lingue.test.mjs) | build già uscite: ogni lingua dell'app vede ogni caso una volta sola, nella lingua giusta
[catalogo](../test/catalogo.test.mjs) | catalogo: solo gli admin
[categorie_pubbliche](../test/categorie_pubbliche.test.mjs) | categorie pubbliche: archivio vuoto e richiesta senza account
[catena_amici_http](../test/catena_amici_http.test.mjs) | Catena tra amici: la classifica cambia alla mezzanotte di Roma
[cervello](../test/cervello.test.mjs) | Selezione del servizio predefinito
[classifica_limite](../test/classifica_limite.test.mjs) | La classifica restituisce il piazzamento anche fuori dai primi cento
[classifica_lingua](../test/classifica_lingua.test.mjs) | classifica: la lingua del giocatore arriva nella riga
[club_invita_http](../test/club_invita_http.test.mjs) | Invito a un Club via HTTP: permessi e lista unica dopo un nuovo invio
[club_ricerca](../test/club_ricerca.test.mjs) | Ricerca club per nome e sigla con filtri combinati
[club_uscita](../test/club_uscita.test.mjs) | L'uscita del capo passa il ruolo al membro rimasto anche con un reinvio
[collezione_mondiale](../test/collezione_mondiale.test.mjs) | La Collezione mondiale conserva i ticket quando manca il risultato storico
[condivisione](../test/condivisione.test.mjs) | condivisione: disattivata per impostazione predefinita
[copertine_admin](../test/copertine_admin.test.mjs) | copertine dei casi: rifai con nota, 3 proposte, scegli, ripristina
[crescita_primi_giorni](../test/crescita_primi_giorni.test.mjs) | primi giorni: la sequenza parte spenta e non accumula inviti saltati
[daily_archivio_date](../test/daily_archivio_date.test.mjs) | L’Archivio Daily fa scorrere la finestra di 30 giorni alla mezzanotte di Roma
[daily_lingue](../test/daily_lingue.test.mjs) | Daily: il tema settimanale è tradotto senza cambiare il Daily
[daily_scheda](../test/daily_scheda.test.mjs) | Daily senza spoiler in sei lingue, griglia e anteprima
[date_5a](../test/date_5a.test.mjs) | giorni civili a Roma, anno bisestile, fine anno e cambi di ora
[diario](../test/diario.test.mjs) | Frequenza settimanale del diario
[diario_lingue](../test/diario_lingue.test.mjs) | diario lingue: Accept-Language e paese
[difficolta_pubblica](../test/difficolta_pubblica.test.mjs) | difficoltà pubblica: stima, livello provvisorio e livello confermato
[duello_inviti_rifiuto](../test/duello_inviti_rifiuto.test.mjs) | Rifiutare un invito a duello lo chiude per entrambe le sessioni
[duello_lingue](../test/duello_lingue.test.mjs) | Classica: il 409 di attesa usa la lingua del giocatore
[eco](../test/eco.test.mjs) | migrazione: sola lettura finché le scritture sono spente, poi una sola volta e senza toccare il salvataggio
[elimina_account_admin](../test/elimina_account_admin.test.mjs) | elimina account dal pannello: conferma col nome utente, tutto cancellato, registro, admin intoccabili
[esempi_6b](../test/esempi_6b.test.mjs) | Esempi · un arrivo, una vittoria e un ritorno, regole spente
[eventi_5a](../test/eventi_5a.test.mjs) | validazione calendario
[eventi_finti_5a](../test/eventi_finti_5a.test.mjs) | tre esempi con sei nomi, date e temi esistenti
[evento_scadenza](../test/evento_scadenza.test.mjs) | L’evento a tempo sparisce all’istante di scadenza
[fasce_tornei](../test/fasce_tornei.test.mjs) | settimane di cambio ora, fasce e confine domenicale
[feedback-allusive](../test/feedback-allusive.test.mjs) | La coda Allusive contiene solo eventi del gioco; Surrexi riceve solo un cursore senza dati
[imbuto](../test/imbuto.test.mjs) | il link di sfida rispetta le varianti regionali e le preferenze del browser
[imbuto_5b](../test/imbuto_5b.test.mjs) | Sfida pubblica · un ospite riapre lo stesso indirizzo in un’altra lingua anche dopo la data indicata
[interruttori_6b](../test/interruttori_6b.test.mjs) | Regole · riferimenti e valori iniziali
[limiti_5a](../test/limiti_5a.test.mjs) | budget separati per IP e famiglia, indipendenti dalla query e dagli id
[motore_lingue](../test/motore_lingue.test.mjs) | la scala: vicine in alto, lontane in basso
[nomi_5a](../test/nomi_5a.test.mjs) | nomi vuoti, lingua brasiliana e catalogo del telefono
[notifiche_ritorno](../test/notifiche_ritorno.test.mjs) | ritorno: richiede attivazione, consenso, fuso e registro verificati
[nuovi](../test/nuovi.test.mjs) | regole mancanti, estremi e valori errati
[pannello_admin](../test/pannello_admin.test.mjs) | numerini: conta gli enigmi in attesa, le segnalazioni e gli errori nuovi; solo per admin
[parere](../test/parere.test.mjs) | parere: ospite e giocatore, foto a parte, nome dell'iPhone e numerino admin
[portata](../test/portata.test.mjs) | senza etichetta un enigma vale come internazionale
[premi_daily](../test/premi_daily.test.mjs) | premi Daily: spenti per impostazione predefinita e legati a un account
[premi_daily_posta](../test/premi_daily_posta.test.mjs) | I badge Daily in attesa restano leggibili anche con la Posta piena
[premio_cosmetico_compatibilita](../test/premio_cosmetico_compatibilita.test.mjs) | un nuovo badge manuale usa il catalogo e la Posta delle app attuali
[primo_accesso_6b](../test/primo_accesso_6b.test.mjs) | Casi generati nel file
[profilo_pubblico](../test/profilo_pubblico.test.mjs) | Profilo pubblico: espone solo i campi pubblici e distingue le risposte di errore
[promemoria_6b](../test/promemoria_6b.test.mjs) | Promemoria · Daily nel fuso del telefono (#244), torneo serale alle 20:50 di Roma
[proposte_lingue](../test/proposte_lingue.test.mjs) | controlli automatici delle proposte in ogni lingua
[pubblicita](../test/pubblicita.test.mjs) | regole della pubblicità: predefinite gentili, le cambia solo l'admin, con controlli
[pubblico_6b](../test/pubblico_6b.test.mjs) | Filtro · riconosce campi annidati e valori privati, accetta ID del catalogo
[qa_catalogo_modalita_lingue](../test/qa_catalogo_modalita_lingue.test.mjs) | ${lingua}: Classica, Lampo e Party usano parole e indizi del catalogo localizzato
[qa_partite_complete](../test/qa_partite_complete.test.mjs) | ${nome} · Classica: coda, errore, tentativo e vittoria reale via API
[qa_risposte_numeri_server](../test/qa_risposte_numeri_server.test.mjs) | il registro riporta i crediti effettivi al limite di saldo e XP
[qualificazioni](../test/qualificazioni.test.mjs) | Le quattro fasce seguono l'orario italiano anche con l'ora legale
[ripristino_6b](../test/ripristino_6b.test.mjs) | Archivio · ripristino in due archivi locali vuoti
[rivali](../test/rivali.test.mjs) | la coda preferisce gli umani, rispetta annullamento e separazione della Classificata
[saghe](../test/saghe.test.mjs) | la saga entra nel pannello come 5 bozze, una volta sola, e nessun giocatore la vede
[saldi_6b](../test/saldi_6b.test.mjs) | Punti e monete · limiti e arrotondamento del premio dimezzato
[segnala_blocca](../test/segnala_blocca.test.mjs) | segnala e blocca: niente più amicizia, inviti o nuove richieste
[segnalati](../test/segnalati.test.mjs) | segnalazioni: per ogni enigma la versione sul server, i 👍/👎 e le partite
[semaforo](../test/semaforo.test.mjs) | semaforo: verde se passa tutto, rosso con la parola o un numero, giallo con i dubbi
[serie_torneo](../test/serie_torneo.test.mjs) | Regole ordinarie e mondiali, inclusi i tre criteri in una finale 5–5
[server_tornei_daily_classifica](../test/server_tornei_daily_classifica.test.mjs) | Torneo serale: apre alle 21 di Roma e chiude alle 21:30, anche in estate
[sfida_amici_esito](../test/sfida_amici_esito.test.mjs) | sfida tra amici: esiti visibili dopo aver giocato e reinvio senza un secondo premio
[sfida_diretta](../test/sfida_diretta.test.mjs) | la sfida diretta richiede un primo avvio ospite con link valido
[stanza_capienza_2v2](../test/stanza_capienza_2v2.test.mjs) | Una stanza 2 contro 2 accetta quattro giocatori e conserva il posto al reinvio
[stanza_uscita](../test/stanza_uscita.test.mjs) | Uscire dalla sala d'attesa trasferisce la guida e chiude la stanza quando resta vuota
[temi_feste](../test/temi_feste.test.mjs) | aspetto: i nomi delle sette feste seguono la lingua richiesta
[torneo_nascondi](../test/torneo_nascondi.test.mjs) | torneo annullato: lo tolgo io, l'altro giocatore lo vede ancora
[torneo_nascondi_http](../test/torneo_nascondi_http.test.mjs) | Togli dall'elenco via HTTP vale per il proprio account anche su due sessioni
[torneo_party_risultato](../test/torneo_party_risultato.test.mjs) | risultato Party privato: soltanto organizzatore e iscritti vedono le tre fasi
[torneo_serale_reinvio](../test/torneo_serale_reinvio.test.mjs) | Torneo serale: lo stesso esito su due sessioni aggiorna la classifica una volta
[torneo_weekend_chiusura](../test/torneo_weekend_chiusura.test.mjs) | Il Torneo del weekend conserva il risultato alla mezzanotte di Roma
[versione_pubblica](../test/versione_pubblica.test.mjs) | versione pubblica: senza avviso il client riceve versione nulla
