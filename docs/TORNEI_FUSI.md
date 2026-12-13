# A che ora si gioca?

Il mercoledì 9 dicembre 2026 le 21 di Roma sono le 15 a New York e le 17 a San Paolo. Chi lavora può perdere il torneo anche se vede l’ora giusta.

- [Qualificazioni](https://github.com/Cindrime/Affinity/blob/422f0148/eco/qualificazioni.js#L13-L24). Il server decide in ora italiana, mercoledì, venerdì e domenica alle 21 e sabato alle 16. Il telefono [converte l’orario](https://github.com/Cindrime/Affinity/blob/422f0148/apps/gioco/lib/schermate/tornei_online.dart#L17) per [scelta e conferma](https://github.com/Cindrime/Affinity/blob/422f0148/apps/gioco/lib/schermate/tornei_online.dart#L257-L264).
- [Serale](https://github.com/Cindrime/Affinity/blob/422f0148/worker.js#L1052-L1060). Vale l’ora di Roma. La schermata [scrive sempre 21:00](https://github.com/Cindrime/Affinity/blob/422f0148/apps/gioco/lib/schermate/torneo_serale.dart#L84-L96). Questa bozza lascia invariato il serale.

| Scelta | Vantaggio | Limite |
|---|---|---|
| Mostrare l’ora del telefono | Tutti capiscono quando entrare | La partita può ancora cadere in orario di lavoro |
| Più fasce regionali | Si può giocare anche la sera nelle Americhe | Con pochi iscritti i tavoli rischiano di restare vuoti |
| Partenza a tavolo pieno | Nessun orario da ricordare | Attesa incerta, soprattutto di notte |

Consiglio una prova sulle qualificazioni. Il pannello amministrativo permette di attivarla e spegnerla. I gruppi seguono Roma, New York, Los Angeles e San Paolo. Per esempio a Chicago si gioca alle 20 quando New York segna le 21. Si mantiene una sola prenotazione per settimana di gara.

Il telefono può inviare il fuso in `fuso` o `X-Timezone` sia nella lista sia all’iscrizione. In mancanza si usa il fuso della richiesta Cloudflare, poi Roma. Il fuso serve a proporre un turno, non certifica la residenza. Spegnendo la prova rimangono validi i tavoli già creati.
