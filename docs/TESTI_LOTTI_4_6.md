# Testi dei lotti 4–6 · verifica del 13 dicembre 2026

Ho confrontato 125 gruppi di testi per i giocatori, ciascuno in italiano, inglese, spagnolo, francese, tedesco e portoghese brasiliano. Tutte le 750 stringhe sono presenti e non vuote. Nessun segnaposto da sostituire. La tabella riporta la lunghezza massima in caratteri Unicode per lingua. Include anche le bozze, ciascuna alla revisione indicata nel link.

| Lotto e fonte | IT | EN | ES | FR | DE | PT-BR |
|---|---:|---:|---:|---:|---:|---:|
| 4 · [60 frasi](https://github.com/Cindrime/Affinity/blob/8d925c019b17e258254f673e55909f9b96bf6932/eco/frase_giorno_5a.json) |47|38|43|47|42|40|
| 4 · [Daily saltato](https://github.com/Cindrime/Affinity/blob/8d925c019b17e258254f673e55909f9b96bf6932/eco/promemoria_daily_5a.json) |62|60|58|72|76|64|
| 5 · [Manutenzione](https://github.com/Cindrime/Affinity/blob/415dc72228a807d709effefa0798f2310edc456f/eco/manutenzione.json) |41|48|74|41|72|48|
| 5 · [Istruzioni](https://github.com/Cindrime/Affinity/blob/8bc96deff429af370a9d2e52168ba0200cb8985a/eco/sfide_giorno_5a.json) |39|49|42|61|45|42|
| 5 · [60 anagrammi](https://github.com/Cindrime/Affinity/blob/8bc96deff429af370a9d2e52168ba0200cb8985a/eco/sfide_giorno_5a.json) |10|10|8|10|10|8|
| 6 · [Benvenuto](https://github.com/Cindrime/Affinity/blob/595ff2326152bc2a2afb451f6f1e47e97d13ec9c/eco/benvenuto_posta_5a.json) |69|55|70|58|66|59|
| 6 · [Serie a rischio](https://github.com/Cindrime/Affinity/blob/ea5d59d2672a92aadda6dbc1be8e1316fc629572/eco/serie_rischio_5a.json) |78|65|70|68|72|78|

## Punti da rivedere

- **Anagramma 19.** Il tedesco «Bergsee» specifica un lago di montagna. Le altre lingue indicano un lago generico. «See» con la prima lettera fissa lascerebbe due lettere uguali. Per mantenere il gioco risolvibile senza mostrare la soluzione, conviene scegliere un altro soggetto comune.
- **Frase 50.** Italiano e inglese suggeriscono una via d’uscita. Le altre quattro lingue suggeriscono di tornare indietro. Scegliere se conservare la sorpresa del paradosso in tutte e sei.
- **[Posta programmata](https://github.com/Cindrime/Affinity/blob/7712b71a2810d59e24018e51c764ea1baec6e175/eco/posta_programmata_5a.js).** Il pannello accetta fino a 300 unità UTF-16 per lingua. Se manca una traduzione invia l’italiano. La verifica dei messaggi futuri richiede il testo inserito dall’amministratore.

Tutte le frasi rispettano il limite di 80 caratteri. Frasi e soluzioni sono distinte all’interno di ciascuna lingua. Le istruzioni concordano sulla prima lettera fissa, il benvenuto sui cinque indizi e il promemoria sulla mezzanotte di Roma. Verifica sui file, senza prova di impaginazione sul dispositivo.
