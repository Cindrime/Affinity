# Domeniche di cambio ora nel 2026

Il Daily cambia il 29 marzo alle 22 UTC e il 25 ottobre alle 23 UTC. La fascia di domenica si chiude alle 21 di Roma, salvo New York dove si applicano le 21 locali con fasce abilitate.

| Fuso | Avviso del torneo serale il 29 marzo | 25 ottobre | Finestra locale 08–22 |
|---|---|---|---|
| Honolulu (UTC−10) | 08:50 | 09:50 | sì |
| New York | 14:50 | 15:50 | sì |
| Roma | 20:50 | 20:50 | sì |
| Kathmandu | 00:35 del lunedì | 01:35 del lunedì | no |
| Kiritimati (UTC+14) | 08:50 del lunedì | 09:50 del lunedì | sì |

Eseguire `node --import ./test/registra.mjs --test test/{fusi_5a,fasce_tornei,promemoria_6b}.test.mjs`.
La prova verifica l’archivio e le fasce reali del server. Per gli avvisi calcola gli orari attesi e verifica staticamente il sorgente Dart. Resta da controllare su dispositivo il silenzio notturno e il passaggio all’ora legale. In particolare aggiungere 24 ore a un avviso può spostarlo di un’ora.
