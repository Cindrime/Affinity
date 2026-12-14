# Controlli del gioco · 13 dicembre

[Prova locale](PROVE_6B.md) · [Test e documenti](COPERTURA_6B.md) · [Licenze e registri](DATI_6B.md)

## 1–3 · Dati pubblici, saldo e calendario

- [Elenco e test delle risposte](../test/pubblico_6b.test.mjs) · 19 letture, 10 file dei motori, una riga di percentuali e 5 conferme di invio. Nessuna traccia delle credenziali e degli identificativi fittizi cercati. Gli ID degli enigmi sono pubblici. I file binari sono controllati per confronto dei valori. Il campione esclude le rotte di autenticazione, che devono restituire una sessione, e non garantisce tutte le combinazioni di dati.
- [Saldo](../test/saldi_6b.test.mjs) · Provate 2.500 combinazioni di tentativi e indizi. Il premio dimezzato di 27 monete diventa 14. Una spesa di 11 con saldo 10 viene rifiutata. Il saldo si ferma a 10 milioni. Gli XP sono separati dalle monete. L’[addizione degli XP](../eco/ledger.js#L53) non ha un limite esplicito per valori enormi.
- [Serie degli accessi](../test/calendario_6b.test.mjs) · Verificati cambio di fuso, mezzanotte, giorno saltato e ora ripetuta. Il riferimento del server è Roma. La serie degli accessi e quella delle parole Daily sono conteggi distinti.

**Cambio d’ora** · Il [server](../eco/utenti.js#L1294) usa il giorno precedente del calendario di Roma. Il [confronto locale](../tool/cambio_ora_6b.mjs) deve indicare 15 monete al secondo accesso sia il 30 marzo 2026 alle 00:15 sia il 25 ottobre alle 23:15. Con [due richieste nella stessa giornata](../test/verifica_ora_5b.test.mjs) la seconda vale zero. Il terzo giorno consecutivo vale 20.

## 4 · Promemoria

Il [Daily](../apps/gioco/lib/servizi/notifiche.dart#L19) segue il fuso del telefono. Se l’ora è fuori dalla fascia 8–21, il promemoria passa alle 19 locali. A Tokyo le 19 restano le 19. Il [torneo serale](../apps/gioco/lib/servizi/notifiche.dart#L240) segue le 20:50 di Roma, che possono cadere di notte per chi viaggia.

Il [test](../test/promemoria_6b.test.mjs) verifica gli orari, le chiavi dei testi e le sei lingue. Non è stato spedito alcun messaggio. Resta da controllare sul telefono la lingua dopo il cambio delle preferenze e l’orario quando si viaggia. Per le [notifiche remote](../worker.js#L212) manca il testo nella lingua scelta se il mittente non lo inserisce. In quel caso si usa l’italiano.

## 5–7 · Backup, comandi e anteprime

- [Ripristino riuscito](../test/ripristino_6b.test.mjs) su archivi vuoti in memoria. Un giocatore fittizio con 42 monete e tre enigmi. Verificati conteggio delle chiavi, profilo, salvataggio, totale, primo e ultimo enigma. Nessun dato reale.
- [Elenco degli interruttori](../tool/interruttori_6b.mjs) · 49 voci censite al 14 dicembre 2026 con stato iniziale, posizione e riga. Per i premi mensili, la notifica di ritorno e l’importazione JSON indica anche la sezione del pannello. Il valore iniziale può differire da quello scelto dall’amministratore. Legge le modalità e le opzioni pubblicitarie e controlla i riferimenti per gli altri comandi censiti. Le regole create liberamente dal pannello e le opzioni presenti solo nelle bozze non sono enumerabili da main.
- [Anteprime](../test/anteprime_6b.test.mjs) · Sei sfide in sei lingue e, separatamente, 60 combinazioni della [scheda Daily](https://github.com/Cindrime/Affinity/pull/213) superano le soglie di prova di 60 caratteri per il titolo e 160 per la descrizione. Sono soglie editoriali. Ogni piattaforma può troncare il testo diversamente. L’[invito amici](../worker.js#L6329) ha ancora una pagina italiana senza titolo e descrizione Open Graph dedicati.

## 8–10 · Testi ed esempi

[20 messaggi in sei lingue](MESSAGGI_6B.csv) per tornei, rivali, biblioteca, importazione e altre schermate. Solo proposte. [Verifica delle licenze](DATI_6B.md). I [dati di esempio](ESEMPI_6B.json) sono per la prova locale. L’imbuto mostra un arrivo, una vittoria e un ritorno. Il badge della [#167](https://github.com/Cindrime/Affinity/pull/167) resta spento. Abilitato solo nella simulazione, viene assegnato una volta e non viene duplicato al secondo passaggio. Le regole della [#203](https://github.com/Cindrime/Affinity/pull/203) sono esempi da leggere separatamente, non un file da caricare nel pannello reale.
