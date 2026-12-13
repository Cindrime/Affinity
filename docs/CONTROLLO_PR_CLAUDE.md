# Sei proposte di Allusive · 13 dicembre

Verifica su [main](https://github.com/Cindrime/Affinity/commit/422f014). Git ha simulato le sei proposte con main e le 15 coppie. Nessun conflitto con main. Un solo conflitto fra proposte, fra #192 e #203 nei file `apps/gioco/assets/lingue/{de,en,es,fr,pt}.json`. Conservare entrambe le serie di frasi quando si decide di unirle.

Proposta | Cosa cambia e cosa resta da provare | Conflitti con main / altre | Controllo rosso
---|---|---|---
[#192](https://github.com/Cindrime/Affinity/pull/192) | Collega la nuova grafica. Verificare su telefono le etichette lunghe e il comportamento se una risorsa manca. | No / #203 | [Worker](https://github.com/Cindrime/Affinity/runs/151088087842)
[#197](https://github.com/Cindrime/Affinity/pull/197) | Quattro pesi opzionali. Provare zeri, somma errata e ripetibilità prima di cambiare le percentuali. | No / no | [Worker](https://github.com/Cindrime/Affinity/runs/151065890175)
[#200](https://github.com/Cindrime/Affinity/pull/200) | Scarica le percentuali. Provare archivio vuoto, parte alterata e interruzione sul telefono per evitare di mescolare versioni. | No / no | [Worker](https://github.com/Cindrime/Affinity/runs/151076391732)
[#202](https://github.com/Cindrime/Affinity/pull/202) | Confronta punteggi provvisori per 20 soluzioni. Verificare copertura e duplicati prima di usare i risultati. | No / no | [Worker](https://github.com/Cindrime/Affinity/runs/151080352591)
[#203](https://github.com/Cindrime/Affinity/pull/203) | Salvaserie e prima partita guidata. Provare cambio di fuso e doppia richiesta di recupero da due telefoni. | No / #192 | [Worker](https://github.com/Cindrime/Affinity/runs/151081068899)
[#205](https://github.com/Cindrime/Affinity/pull/205) | Aggiorna la barra in basso e la prova web. Restano le prove della barra con caratteri grandi. | Già presente / no | [Worker](https://github.com/Cindrime/Affinity/runs/151083028394) e schermate su main

Il controllo esterno Worker fallisce su tutti e sei i rami. GitHub riporta solo il riferimento alla compilazione esterna. La causa e la novità del guasto non sono verificabili da questi log. Su [main dopo #205](https://github.com/Cindrime/Affinity/actions/runs/49115540166) il Worker e il web passano. I tre file della #205 corrispondono alla versione integrata. I 197 test server passano.

Le [tre prove delle schermate](https://github.com/Cindrime/Affinity/actions/runs/49115540166/job/151084871748) fallivano [anche prima](https://github.com/Cindrime/Affinity/actions/runs/49109908157/job/151067020382). Due Home cercano il nome di SURREXI quando è nascosto. ShopMonete cerca un elemento assente. Nessun nuovo errore identificato in queste prove.

## Ordine consigliato

1. #205 è già presente. Valutare [#197 aggiornata](https://github.com/Cindrime/Affinity/pull/226), poi [#200 aggiornata](https://github.com/Cindrime/Affinity/pull/227). Lasciare i pesi disattivati fino alla verifica.
2. [#202 aggiornata](https://github.com/Cindrime/Affinity/pull/228) è facoltativa. GitHub e la cronologia la collocano sulla #197, come la #200. Tenerla separata finché i risultati sono provvisori.
3. Valutare [#203 aggiornata](https://github.com/Cindrime/Affinity/pull/229) e #192 solo dopo aver concordato i cataloghi. #192 è rimasta in sola lettura. Per ogni proposta scegliere una sola versione fra originale e copia.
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
