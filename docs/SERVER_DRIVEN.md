# Cosa possiamo cambiare senza aggiornare l’app?

| Area | Oggi | Quando serve un aggiornamento |
|---|---|---|
| [Feste](../eco/temi_feste.js#L32) e [aspetto](../eco/aspetto.js#L246) | Il server sceglie i giorni e pubblica il tema | Per un effetto che il telefono non sa disegnare |
| [Daily](../worker.js#L1706) | Il server sceglie l’enigma. Il telefono ha anche un catalogo di riserva | Per cambiare i comandi della partita |
| [Titoli](../apps/gioco/lib/servizi/premi.dart#L211) | Il catalogo di base è dentro l’app | Per aggiungere comportamenti ai titoli |
| [Widget](../apps/gioco/lib/servizi/widget_home.dart#L8) | L’app passa i dati al widget | Per cambiare il disegno nel sistema operativo |
| [Qualificazioni](../eco/qualificazioni.js#L13) | Il server stabilisce le fasce | Per sostituire le [ore scritte nella schermata serale](../apps/gioco/lib/schermate/torneo_serale.dart#L84) |

## Come provare il calendario

Da Admin apri Calendario eventi. Compila i sei nomi, le date comprese, il tema e la modalità. Attiva la bozza, poi il calendario. Controlla cosa appare oggi a Roma. Spegnendo il calendario tutto sparisce dalla risposta pubblica `GET /api/eventi`. Il premio è solo un’indicazione. Per mostrare questa risposta nel gioco servirà un primo collegamento dell’app.

## Dieci proposte, in ordine di utilità

1. Calendario nella Home — semplice, riusa la scheda del giorno.
2. Orari del serale — semplice, serve la conversione sul telefono.
3. Modalità in evidenza — semplice, apre pulsanti già disponibili.
4. Avvisi di manutenzione — semplice, con scadenza automatica.
5. Testi dei titoli — media, servono sei traduzioni e un testo di riserva.
6. Ordine delle storie — media, conservando i progressi.
7. Suggerimenti di SURREXI — media, filtrati per lingua.
8. Rotazione dei contenuti del widget — media, rispettando i limiti di iOS.
9. Calendario delle missioni — impegnativa, verificando i premi già ottenuti.
10. Regole dei tornei — impegnativa, mantenendo le vecchie regole fino a fine partita.
