# Controllo delle sei proposte

Confronto con [main](https://github.com/Cindrime/Affinity/commit/422f01489ced18adde3e199ae74c09f4f77a82bf). Tutte le sei proposte si applicano singolarmente senza conflitti. Delle 15 coppie provate con git merge-tree una sola ha conflitti, **#192 con #203**, nei file de.json, en.json, es.json, fr.json e pt.json in [lingue](../apps/gioco/assets/lingue). Conservare le chiavi di entrambe. Nessuna modifica alla #192.

|Proposta e controlli|Cosa cambia|Rischio e prova mancante|Copia pulita|
|---|---|---|---|
|[#192](https://github.com/Cindrime/Affinity/pull/192/checks)|Nuova grafica|Provare badge senza immagine e scritte lunghe su telefono piccolo|Solo lettura|
|[#197](https://github.com/Cindrime/Affinity/pull/197/checks)|Quattro pesi opzionali|Provare pesi tutti nulli e confronto fra telefono e server|[#245](https://github.com/Cindrime/Affinity/pull/245)|
|[#200](https://github.com/Cindrime/Affinity/pull/200/checks)|Archivio scaricabile|Provare manifesto vuoto e download interrotto per evitare parti miste|[#246](https://github.com/Cindrime/Affinity/pull/246)|
|[#202](https://github.com/Cindrime/Affinity/pull/202/checks)|Confronto provvisorio su 20 soluzioni|Campione piccolo, manca verifica su parole indipendenti|[#247](https://github.com/Cindrime/Affinity/pull/247)|
|[#203](https://github.com/Cindrime/Affinity/pull/203/checks)|Prima partita e salvaserie|Provare cambio del giorno e arrivo da link con regole modificate|[#248](https://github.com/Cindrime/Affinity/pull/248)|
|[#205](https://github.com/Cindrime/Affinity/pull/205/checks)|Prove web e barra inferiore|Già inclusa con [7411bd04](https://github.com/Cindrime/Affinity/commit/7411bd04e6304f89268ea1d2ed28fa060b27e11b). Sintassi Python e differenze verificate. Resta la prova visiva su schermo stretto|Già integrata|

**CI** · Su tutte e sei è rosso Workers Builds. GitHub espone il collegamento al servizio esterno, senza il messaggio di errore. Il problema compare anche sulla #205 già integrata. Su main il controllo è verde. Causa comune e origine delle singole anomalie da confermare dai log. Nessuna build avviata.

**Ordine consigliato** · Prima #197, poi #200, quindi #202. Le originali #200 e #202 partono entrambe dalla #197. Le copie seguono l'ordine indicato, con i soli tre commit della #202 sopra la copia della #200. Scegliere una sola serie. Proseguire con #192 e integrare le traduzioni sulla linea della #203 prima di unirla. Non occorre ripetere #205.
