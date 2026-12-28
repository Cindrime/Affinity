# Allusive · Quanto cambia la partita successiva

Prove locali sul ramo `codex/allusive-collezione-3d` dopo `cb005ce1`. I numeri descrivono i campioni indicati. Tutti i profili, i tempi di risposta e le reti sono simulati. Nessun dato di produzione.

## Party TV

Confronto fra interruttore spento e acceso, stesso seme iniziale 4027. Per ogni formato e configurazione, 1.000 coppie di partite nella stessa stanza, quattro telefoni, enigmi di servizio simulati e avanzamento per scadenze. Si usa il percorso di rivincita della TV. Una coppia conta una sola volta anche quando ricompare più di un tema o spunto nella stessa posizione.

| Serata | Coppie con ripetizioni prima | Con rotazione |
|---|---:|---:|
| Nessuno è innocente | 285 | 0 |
| Famiglia cosmica | 636 | 0 |
| Amici per caso | 631 | 0 |

In *Nessuno è innocente* il doppio incarico di Impostore nella stessa serata scende da 504 a 101 su 2.000 serate per configurazione. Il sorteggio resta possibile per tutti i presenti. La misura riguarda solo i round osservati. Restano possibili richiami tra posizioni diverse, liste esaurite e nuove stanze. Regole per la redazione nella [guida Party](../party/LEGGIMI.md).

## Avventura, Detective e minigiochi

- [Ritmo dei mondi e rotazione dei minigiochi](RITMO_MONDI_MINI.md) descrive i percorsi già salvati, i limiti dei cataloghi piccoli e il confronto delle valutazioni in Ponte.
- [Deduzioni e piste](DEDUZIONI_DETECTIVE.md) documenta la scorciatoia del primo sospettato, la conservazione dei segnalibri e i moventi che il testo chiarisce solo alla fine. Contiene anticipazioni.

## Progressione

Il [confronto su 180 giorni](ECONOMIA_180.md) copre 51.840 partite, con il recupero dei premi spento e acceso. Il ritmo con cui entrano nuovi enigmi cambia molto il saldo finale. Prezzi e soglie restano invariati. Il telefono separa una stima dall'importo confermato. I movimenti di partita, Daily e livello vengono inviati in ordine per sessione, poiché le risposte includono un saldo assoluto senza numero di sequenza.

La coda principale contiene 200 movimenti. Se si riempie, il dispositivo accoda gli ulteriori movimenti in una riserva locale dello stesso profilo, finché la memoria locale permette la scrittura. Verificato il reinvio ordinato di 202 movimenti dopo la riconnessione. La prova non estende la serializzazione a tutte le altre rotte, ad esempio Ruota e Forziere.

## 2 contro 2 e Battaglia

Quattro giocatori, 1.000 partite per riga, seme 807, con l'arbitro del server in memoria. Probabilità indipendente di soluzione del 55% per tutti nel gruppo pari. Nel gruppo misto 85%, 45%, 65% e 25%, alternando A e B nel 2 contro 2. Tempi di soluzione distribuiti fra 5 e 115 secondi e tentativi non risolutivi fra 0 e 90. Le colonne sono misure separate e possono sovrapporsi.

| Partite | Vince chi era dietro dopo il primo | Parità in testa prima dell'ultimo | Vince chi era dietro prima dell'ultimo | Vantaggio già irrecuperabile | Parità finale |
|---|---:|---:|---:|---:|---:|
| 2 contro 2, pari | 277 | 518 | 0 | 464 | 10 |
| 2 contro 2, misto | 171 | 340 | 0 | 653 | 3 |
| Battaglia, pari | 564 | 115 | 269 | 24 | 0 |
| Battaglia, misto | 451 | 101 | 155 | 49 | 0 |

Con un punto per enigma il terzo round del 2 contro 2 può sciogliere un pareggio. Sul 2–0 l'app suggerisce di difendere il vantaggio o di conquistare il 2–1. I tre round restano giocabili. In Battaglia il server comunica il posto calcolato prima degli arrotondamenti. Due primi a pari merito sono seguiti dal terzo. Un ritiro esplicito prima della fine esclude dai premi. Una temporanea assenza di rete resta recuperabile. Verifiche separate coprono gli ex aequo, il tetto dei premi e l'uscita a podio già stabilito.

## Sessioni prolungate

Il test Flutter apre e chiude 120 partite di Classica in allenamento offline a 430 × 932. Usa la tastiera di gioco, invia un tentativo e la soluzione, controlla il risultato e avanza di un minuto virtuale per partita. Tra le partite lascia tempo al decoder immagini. A ogni chiusura controlla che non restino callback di animazione in attesa.

| Minuti virtuali | Memoria residente del processo di test | Cache immagini | Immagini in attesa o attive | Callback di animazione | Mediana di apertura nel blocco |
|---|---:|---:|---:|---:|---:|
| 30 | 519 / 518 MiB | 19.071 KiB | 0 | 0 | 85 / 83 ms |
| 60 | 525 / 526 MiB | 19.071 KiB | 0 | 0 | 57 / 44 ms |
| 120 | 532 / 543 MiB | 19.071 KiB | 0 | 0 | 45 / 42 ms |

La barra separa due esecuzioni consecutive. Un solo valore indica che le due misure coincidono. La memoria residente del processo di test cresce rispettivamente di 13 e 25 MiB tra il primo e l'ultimo campione. Comprende il motore e l'ambiente di prova e può variare quando vengono liberati oggetti inutilizzati. Questi dati non escludono una perdita di memoria. La prova non simula due ore di rendering continuo e non misura temperatura, batteria o fotogrammi al secondo su iPhone.

## Riproduzione delle prove mirate

Dalla radice del progetto con dipendenze disponibili, Node 24 e Flutter.

```bash
node --import ./test/registra.mjs --test test/{party_varieta,rimonte_stanza,economia_180}.test.mjs
cd apps/gioco
flutter test --no-pub -j 2 -r expanded test/{ritmo_mondi_mini,ordine_detective,rimonte_stanza,sessione_prolungata,listino_daily,coda_ricevute}_test.dart
```
