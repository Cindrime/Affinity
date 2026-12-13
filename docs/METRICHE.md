# Metriche dei nuovi giocatori

Il riepilogo raggruppa i conteggi per giorno del primo evento utile, nel fuso Europe/Rome. Se l’app invia il primo avvio, quella è la data di partenza. Per le versioni precedenti la data può coincidere con il primo evento osservato. Un’installazione osservata è quindi una stima per dispositivo o browser. La stessa persona può comparire più di una volta se usa più dispositivi. [Raggruppamento degli eventi](../eco/imbuto.js)

| Indicatore | Cosa conta |
|---|---|
| Installazioni osservate | Dispositivi e browser visti per la prima volta. Un primo evento di avvio che dichiara un’app già installata viene escluso. |
| Prima partita | Installazioni osservate con almeno un evento di partita. |
| Prima parola trovata | Installazioni osservate con almeno una partita risolta. |
| Ritorno il giorno dopo | Installazioni osservate con almeno un evento accettato esattamente il giorno successivo. La percentuale include solo i gruppi per cui quel giorno è terminato. |
| Attività dopo sette giorni | Installazioni osservate con almeno un evento accettato dal settimo giorno in poi. La percentuale include solo i gruppi per cui il settimo giorno è terminato. |

Un ritorno al giorno 8 rientra nell’attività dopo sette giorni. Nel test locale su tre installazioni fittizie, un ritorno al giorno 1 produce il 33%. Due ritorni dal giorno 7 in poi, uno al giorno 7 e uno al giorno 8, producono il 67%.

## Misure che mancano

- Il riepilogo dell’imbuto non distingue il ritorno esattamente al giorno 3 o al giorno 7.
- Per sapere dopo quante partite si interrompe l’attività serve un conteggio delle partite per fascia, con una finestra di inattività già trascorsa. Per l’uscita durante la prima partita servono conteggi distinti di avvio e uscita.
- Per confrontare le modalità servono numeratori e denominatori dei ritorni raggruppati per modalità della prima partita. I conteggi delle aperture indicano l’uso delle modalità.

Il riepilogo espone totali aggregati. Il calcolo usa internamente un’impronta dell’installazione per evitare duplicati. L’informativa descrive già il conteggio anonimo delle modalità aperte. Prima di aggiungere nuove misure, va verificato se esplicitare la misurazione dei ritorni e la durata di conservazione di impronte e totali. [Test dell’imbuto](../test/imbuto.test.mjs) · [Testo dell’informativa](../strumenti/legale/testi.py)
