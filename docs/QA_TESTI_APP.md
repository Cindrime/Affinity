# Revisione dei testi dell’app

L’italiano è la sorgente delle chiavi. I cinque cataloghi stranieri hanno le stesse 3.007 chiavi. L’analisi statica ha confrontato 2.894 voci nel perimetro e 2.337 chiavi letterali usate in 142 file Dart. Le voci tecniche e le modalità escluse sono state filtrate.

| Lingua | Chiavi letterali mancanti | Valori identici all’italiano da filtrare | Segnaposto con conteggio diverso |
|---|---:|---:|---:|
| en | 0 | 75 | 0 |
| es | 0 | 138 | 0 |
| fr | 0 | 68 | 0 |
| de | 0 | 72 | 1 |
| pt-BR | 0 | 125 | 0 |

Le uguaglianze comprendono nomi propri, termini condivisi e modelli con soli segnaposto. L’unico valore vuoto in ciascun catalogo è una chiave tecnica. Il conteggio dei segnaposto in tedesco differisce perché il nome dell’impostore è ripetuto e l’app lo sostituisce in entrambe le posizioni.

## Riscontri da correggere o verificare

| Dove | Testo attuale | Esito |
|---|---|---|
| Filo, partita ([sorgente](../apps/gioco/lib/schermate/filo.dart#L36)) | `FILO · …` | Italiano fisso in partita. Usare il nome tradotto già disponibile per la modalità. |
| Torneo serale, partita ([sorgente](../apps/gioco/lib/schermate/online.dart#L224)) | `TORNEO · …` | Italiano fisso. Passare dall’etichetta localizzata del torneo. |
| Duello, partita ([sorgente](../apps/gioco/lib/schermate/modalita.dart#L680)) | `DUELLO · @…` | Italiano fisso. Usare la traduzione di «Duello» prima del nickname. |
| Partita, intestazione del suggerimento ([sorgente](../apps/gioco/lib/schermate/partita.dart#L1197)) | `SUGGERIMENTO · DA «…»` | Italiano fisso. Tradurre l’intestazione con la parola tentata come segnaposto. |
| Daily, tema settimanale ([server](../eco/tema_settimana.js#L8), [app](../apps/gioco/lib/servizi/dati.dart#L971)) | Nomi come «Settimana della cucina» | L’app mostra il nome italiano ricevuto dal server. Localizzare a partire dall’identificativo del tema. |
| Lampo, partita ([sorgente](../apps/gioco/lib/schermate/modalita.dart#L48)) | `LAMPO · …` | Italiano fisso su main al momento dell’analisi. Correzione in [#127](https://github.com/Cindrime/Affinity/pull/127). |
| Daily e Lampo, pt-BR ([catalogo](../apps/gioco/assets/lingue/pt.json#L2582)) | «bónus», «Bónus», «Também podes jogar os dos dias anteriores» | Tre valori da correggere. Correzione in [#126](https://github.com/Cindrime/Affinity/pull/126). |
| Party, tedesco ([catalogo](../apps/gioco/assets/lingue/de.json#L1347)) | La frase usa «indem das Wort erraten wird». | La costruzione passiva rende poco chiaro chi debba indovinare. Proposta «Das richtige Wort kann {nome} jetzt noch retten.» |
| Regole del torneo, tedesco ([catalogo](../apps/gioco/assets/lingue/de.json#L2420)) | «Platz 2 7 Tage, Platz 3 3.» | Esplicitare il premio del terzo posto con «Platz 3 erhält 3 Tage ohne Videos». Verificare anche la variante con rivali simulati. |

La scansione copre le chiavi letterali di `tr` e `trN`, i cataloghi e i punti del sorgente mostrati sopra. Le chiavi costruite durante il gioco e i testi ricevuti dal server richiedono anche prove di schermata.
