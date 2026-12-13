# Controlli del 13 dicembre · Allusive

[Versione controllata](https://github.com/Cindrime/Affinity/commit/422f01489ced18adde3e199ae74c09f4f77a82bf) · Solo osservazioni. Nessun testo del gioco o delle condizioni è stato cambiato.

## R5 · Informativa e termini

- **Prima di pubblicare** chiarire la durata di conservazione per dispositivo. L’[informativa](../legale/privacy.html#L7) parla di statistiche aggregate. Il [conteggio dei ritorni](../eco/imbuto.js#L62) conserva anche un’impronta per distinguere i dispositivi. I 30 giorni del riepilogo non dimostrano che l’impronta venga cancellata. Gli [avvii](../worker.js#L2246) sono esclusi dal registro, altri eventi possono contenere il dispositivo e il [paese](../worker.js#L6414). Verificare cancellazione e informazioni da dare anche agli ospiti.
- Nelle sei informative le 19 sono presentate come orario del promemoria. È l’[orario iniziale](../apps/gioco/lib/servizi/notifiche.dart#L82). Distinguere il promemoria Daily dall’[avviso del torneo](../apps/gioco/lib/servizi/notifiche.dart#L123). Confronta [IT](../legale/privacy.html#L8), [EN](../legale/en/privacy.html#L8), [ES](../legale/es/privacy.html#L8), [FR](../legale/fr/privacy.html#L8), [DE](../legale/de/privacy.html#L8) e [PT-BR](../legale/pt/privacy.html#L8).
- I [termini](../legale/termini.html#L15) indicano acquisti disattivati. Il [valore iniziale](../eco/pubblicita.js#L17) è coerente. Verificare l’impostazione effettiva prima di cambiare l’offerta. Chiarire quali progressi conserva chi entra [da ospite](../eco/imbuto.js#L242). Serve una verifica legale prima di riscrivere i testi.

## R6 · Indizi da rivedere

Le [regole per i nuovi enigmi](../strumenti/enigmi_nuovi/regole.md#L3) escludono numeri, persone e marche. Le formule sono ammesse dal terzo indizio. Il confronto cerca cifre e soluzioni letterali negli indizi del [catalogo italiano](../apps/gioco/assets/dati/enigmi.json) e delle [traduzioni](../apps/gioco/assets/dati/enigmi_lingue.json). Non è un elenco completo di nomi propri o espressioni offensive. Gli enigmi storici possono precedere le regole.

Lingua | Schede | Termini da controllare
---|---:|---
Italiano | 390 | 8, 88, 1755, 1896, 1492 e 79. In enc-G042 compare anche «Cristoforo Colombo». In enc-G057 la data appare già al primo indizio.
Inglese | 392 | H2O in tre quinti indizi. Formula ammessa per posizione.
Spagnolo | 392 | H2O in tre quinti indizi. Stesso criterio.
Francese | 392 | **crayon** è la risposta di aehtra-247 e si legge in «taille-crayon» al terzo indizio. Proposta «On me taille pour me redonner une pointe.» Anche tre H2O da distinguere dalle date.
Tedesco | 392 | H2O in tre quinti indizi. Stesso criterio.
Portoghese brasiliano | 392 | H2O in tre quinti indizi. Stesso criterio.

## R7 · Notifiche locali

Caratteri del corpo, spazi compresi, per [Daily](../apps/gioco/lib/servizi/notifiche.dart#L58) e [torneo](../apps/gioco/lib/servizi/notifiche.dart#L124). Titoli, descrizioni dei canali e messaggi sono presenti. Nessun segnaposto irrisolto nei dodici corpi.

Lingua | Daily | Torneo
---|---:|---:
Italiano | 64 | 89
Inglese | 55 | 97
Spagnolo | 65 | 105
Francese | 62 | 112
Tedesco | 65 | 106
Portoghese brasiliano | 74 | 103

Provare prima il torneo in francese e il Daily in portoghese sullo schermo bloccato. Controllare apostrofi, accenti e la parte finale sui premi. Nessun taglio confermato senza dispositivo.

## R13 · Guide e collegamenti

Nei 14 documenti Markdown della versione controllata, le 12 destinazioni locali dei collegamenti in linea esistono nell’indice Git. L’unico link web del [README](../README.md#L5) usa il vecchio proprietario Affinityla. Per evitare dipendenze da reindirizzamenti usare la [pagina attuale](https://github.com/Cindrime/Affinity/actions/workflows/build-gioco.yml). Nessun flusso avviato.

Il [resoconto storico](TEST_SERVER.md#L3) conta 30 file. Ora sono 33, compresi [diario](../test/diario_lingue.test.mjs), [imbuto](../test/imbuto.test.mjs) e [tornei](../test/server_tornei_daily_classifica.test.mjs). Per il risultato attuale eseguire `npm test`. Aggiungere alla [mappa](MAPPA_SERVER.md#L15) le voci per i nuovi giocatori e i [clic di sfida](../worker.js#L6354).

## R14 · Venti proposte per errori e schermate vuote

Ogni numero apre il testo italiano di partenza. Sono proposte da valutare prima delle traduzioni.

Situazione | Testo proposto
---|---
[1. Nessuna connessione con il ser…](../apps/gioco/assets/lingue/en.json#L13) | Non riesco a collegarmi. Controlla la connessione e riprova.
[2. Errore del server.](../apps/gioco/assets/lingue/en.json#L14) | Il server non ha completato la richiesta. Riprova tra poco.
[3. App Store non disponibile. Rip…](../apps/gioco/assets/lingue/en.json#L19) | L’App Store non risponde. Riprova tra poco.
[4. Acquisto non avviato. Riprova…](../apps/gioco/assets/lingue/en.json#L20) | L’acquisto non è partito. Riprova tra poco.
[5. Acquisto non riuscito. Riprova…](../apps/gioco/assets/lingue/en.json#L25) | Acquisto non riuscito. Controlla lo stato nell’App Store prima di riprovare.
[6. Nessun abbonamento attivo trov…](../apps/gioco/assets/lingue/en.json#L29) | Nessun abbonamento attivo per questo account.
[7. Daily non disponibile in quest…](../apps/gioco/assets/lingue/en.json#L130) | Il Daily non è ancora disponibile. Riprova tra poco.
[8. Nessuna sfida. Sfida un amico…](../apps/gioco/assets/lingue/en.json#L180) | Ancora nessuna sfida. Scegli chi sfidare in Amici.
[9. Percentuali non disponibili. R…](../apps/gioco/assets/lingue/en.json#L219) | Non riesco a caricare le percentuali. Riprova tra poco.
[10. Non è quella. Riprova!](../apps/gioco/assets/lingue/en.json#L323) | Non è la parola giusta. Prova ancora.
[11. Nessun rivale: il capo può sce…](../apps/gioco/assets/lingue/en.json#L385) | Il club non ha un rivale. Ogni settimana il capo può sceglierne uno.
[12. Nessun indovinello: creane uno…](../apps/gioco/assets/lingue/en.json#L426) | Crea il primo indovinello con una parola e tre indizi.
[13. Surrexi non è riuscita a scriv…](../apps/gioco/assets/lingue/en.json#L560) | SURREXI non ha completato il caso. Riprova.
[14. Contenuti non ancora scaricati…](../apps/gioco/assets/lingue/en.json#L626) | Collegati a Internet per scaricare i contenuti mancanti.
[15. Non ci sono abbastanza enigmi…](../apps/gioco/assets/lingue/en.json#L648) | Per iniziare un Filo servono più enigmi.
[16. Nessun enigma da approvare](../apps/gioco/assets/lingue/en.json#L764) | Hai finito la revisione. Nessun enigma in attesa.
[17. Surrexi non è riuscita a crear…](../apps/gioco/assets/lingue/en.json#L838) | SURREXI non ha trovato un enigma adatto. Riprova o cambia tema.
[18. Percentuale non disponibile. R…](../apps/gioco/assets/lingue/en.json#L888) | Non riesco a mostrare la percentuale. Riprova.
[19. Nessun avversario disponibile.…](../apps/gioco/assets/lingue/en.json#L961) | Nessun avversario trovato. Ripeti la ricerca.
[20. Nessun video disponibile in qu…](../apps/gioco/assets/lingue/en.json#L1093) | Al momento non ci sono video. Riprova tra poco.

## R15 · Nomi nelle sei lingue

Daily resta invariato nelle cinque traduzioni delle chiavi italiane che lo contengono. Anche Allusive è conservato. In inglese «Daily missions» traduce «Missioni del giorno» e può sembrare un riferimento alla modalità Daily. Valutare «Today’s missions».

In ogni catalogo convivono 83 frasi con la guida in maiuscolo iniziale e 17 in maiuscolo integrale. Uniformare a **SURREXI** nei testi visibili, inclusa la [notifica](../apps/gioco/assets/lingue/en.json#L75). Conservare i nomi tecnici fra graffe, che vengono sostituiti durante la partita.
