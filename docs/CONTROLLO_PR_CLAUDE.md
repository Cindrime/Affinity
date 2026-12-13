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
