# Lotto ter · 13 dicembre

## Cosa abbiamo verificato

Sulla versione [8d925c0](https://github.com/Cindrime/Affinity/commit/8d925c019b17e258254f673e55909f9b96bf6932) con le prove dei due lotti, npm test ha eseguito 599 casi. Ne sono passati 596. Tre difetti riproducibili sono segnati TODO. Le sei prove Svela sono riuscite usando i file originali del repository mancanti nella copia parziale.

- [Tornei](https://github.com/Cindrime/Affinity/pull/461), [posta](https://github.com/Cindrime/Affinity/pull/465) e [saldo](https://github.com/Cindrime/Affinity/pull/470). Nel simulatore le richieste ripetute non hanno causato doppi addebiti o accrediti nei casi provati.
- Il [Daily](https://github.com/Cindrime/Affinity/pull/467) segue il calendario di Roma. Il [profilo pubblico](https://github.com/Cindrime/Affinity/pull/474) espone i 18 campi attesi nel caso di base. Le [20 operazioni del pannello](https://github.com/Cindrime/Affinity/pull/480) hanno respinto sia l’ospite sia il giocatore.
- Sono pronti [percorso dati](https://github.com/Cindrime/Affinity/pull/482), [guida ai registri](https://github.com/Cindrime/Affinity/pull/483), [procedura di verifica](https://github.com/Cindrime/Affinity/pull/484), [inventario JSON](https://github.com/Cindrime/Affinity/pull/485) e [tempi di prova](https://github.com/Cindrime/Affinity/pull/491).

## Cosa resta

1. [Salvataggi](https://github.com/Cindrime/Affinity/pull/473). Se il salvataggio più vecchio arriva per ultimo, le partite possono tornare da due a una. Il saldo server resta corretto.
2. [Nomi](https://github.com/Cindrime/Affinity/pull/312) e [classifica](https://github.com/Cindrime/Affinity/pull/313). Un’emoji può essere tagliata a metà. Dopo una cancellazione la posizione può restare vecchia fino alla scadenza della cache.
3. Il [limite di dieci recuperi mensili](https://github.com/Cindrime/Affinity/pull/468) è provato solo nel modello. La [verifica degli oggetti posseduti](https://github.com/Cindrime/Affinity/pull/471) è statica. Servono verifiche sul telefono. Le prove di [versione](https://github.com/Cindrime/Affinity/pull/486) non certificano ogni lettore. I [limiti di frequenza](https://github.com/Cindrime/Affinity/pull/481) sono verificati per due famiglie.

Nessuna nuova domanda per Andrei. Le bozze contengono solo verifiche e documentazione.
