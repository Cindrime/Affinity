# Interruttori del server

[Valori di base](../eco/interruttori.js#L43) per utenti, raccolta e ambiente. La colonna 13/12 distingue le accensioni una tantum dal valore di ripiego. Le impostazioni effettive del server possono differire. Esclusi manifesto dell’app e ambiti fuori incarico.

|ID|Base|Accensione 13/12|Rischio se acceso per errore|
|---|---|---|---|
|pagine-utenti|acceso|—|Elenco parziale per chi consulta solo la prima pagina.|
|esito-detective|acceso|—|Operazioni prima accettate possono essere rifiutate.|
|cache5a-daily|acceso|—|Risultati temporaneamente superati.|
|cache5a-classifica|acceso|—|Risultati temporaneamente superati.|
|cache5a-eventi|acceso|—|Risultati temporaneamente superati.|
|reset-regole|acceso|—|Configurazione ripristinata prima del previsto.|
|posta-daily|acceso|—|Premi o movimenti inattesi sui saldi.|
|filtro-nick|acceso|—|Operazioni prima accettate possono essere rifiutate.|
|retro-badge|acceso|—|Attribuzione anticipata di riconoscimenti.|
|frase-giorno|acceso|—|Attivazione prima della verifica editoriale. Pubblica una frase al giorno a mezzanotte di Roma.|
|registro-backup|acceso|—|Conservazione di registrazioni aggiuntive.|
|coerenza-monete|acceso|—|Premi o movimenti inattesi sui saldi.|
|promemoria-ospite|spento|sì|Avvisi non previsti.|
|traguardi-posta|spento|sì|Premi o movimenti inattesi sui saldi.|
|consigli-caricamento|spento|sì|Attivazione prima della verifica editoriale. Rende disponibili trenta consigli brevi in sei lingue.|
|limite-amici|spento|sì|Operazioni prima accettate possono essere rifiutate.|
|limite-club|spento|sì|Operazioni prima accettate possono essere rifiutate.|
|stato-profilo|spento|sì|Informazioni visibili a un pubblico più ampio.|
|reazioni-sfide|spento|sì|Attivazione prima della verifica editoriale. Permette una sola reazione predefinita per sfida conclusa tra amici.|
|conferma-email.premiValore|spento|sì|Operazioni prima accettate possono essere rifiutate.|
|fasce|spento|sì|Cambiano gli orari di iscrizione.|
|annuncio-giorno|spento|sì|Attivazione prima della verifica editoriale. Rende disponibile in Home il messaggio nelle date scelte.|
|eventi|spento|sì|Attivazione prima della verifica editoriale. Mostra ai giocatori gli eventi programmati (ognuno va anche acceso nel calendario).|
|badge|spento|sì|Attribuzione anticipata di riconoscimenti.|
|sfida-diretta|spento|sì|Attivazione prima della verifica editoriale. Chi apre un link di sfida da ospite gioca subito l'enigma, senza l'introduzione.|
|archivio-stagioni|spento|sì|Conservazione di registrazioni aggiuntive.|
|caso-settimana|spento|sì|Attivazione prima della verifica editoriale. Mette in evidenza un caso Detective già approvato ogni lunedì.|
|parola-settimana|spento|—|Attivazione prima della verifica editoriale. Calendario della parola della settimana.|
|bonus-orario|spento|sì|Premi o movimenti inattesi sui saldi.|
|monete.scritture|spento|—|Premi o movimenti inattesi sui saldi.|
|pubblicita.guadagni|spento|—|Cambia quando il giocatore vede gli annunci.|
|pagamenti|spento|—|Flusso di acquisto disponibile prima dei controlli.|
|pubblicita.senzaPubblicita|acceso|—|Cambia quando il giocatore vede gli annunci.|
|pubblicita.video|acceso|—|Cambia quando il giocatore vede gli annunci.|
|pubblicita.premioIndizio|acceso|—|Premi o movimenti inattesi sui saldi.|
|pubblicita.premioScudo|acceso|—|Premi o movimenti inattesi sui saldi.|
|pubblicita.premioDoppioDaily|acceso|—|Premi o movimenti inattesi sui saldi.|
|pubblicita.premioRuota|acceso|—|Premi o movimenti inattesi sui saldi.|
|pubblicita.interstiziali|spento|—|Cambia quando il giocatore vede gli annunci.|
|pubblicita.saltaDopoVideo|acceso|—|Cambia quando il giocatore vede gli annunci.|
|espansioni.auto|spento|sì|Contenuti distribuiti senza la revisione prevista.|
|espansioni.pubblicaDaSola|acceso|—|Contenuti distribuiti senza la revisione prevista.|
|categorie-pareri|spento|sì|Attivazione prima della verifica editoriale. Permette di filtrare i pareri per idea, errore, enigma o altro.|
|novita-app|spento|sì|Attivazione prima della verifica editoriale. Pubblica le ultime cinque novità con la versione corrispondente.|
|allarme-errori|spento|sì|Avvisi non previsti.|
|sola-lettura|spento|—|Scritture di gioco interrotte.|
|pagamenti.sandbox|spento|—|Acquisti di prova trattati nel percorso di verifica.|
|ambiente.saghe|acceso|—|Attivazione prima della verifica editoriale. Gli episodi delle saghe entrano da soli tra i casi da approvare. Si cambia su Cloudflare (SAGHE_SPENTE).|
|ambiente.condivisione|acceso|—|Informazioni visibili a un pubblico più ampio.|
