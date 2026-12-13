# Orari fissi del torneo serale

Nelle schermate e nelle chiavi italiane dei cataloghi questi quattro testi mostrano un orario fisso senza indicare il fuso. Tradurre le cifre in formato a 12 ore non converte l’istante. Il [torneo](../apps/gioco/lib/schermate/torneo_serale.dart#L9) segue Roma.

|Posizione|Testo attuale|Proposta con giorno e ora del dispositivo|
|---|---|---|
|[90](../apps/gioco/lib/schermate/torneo_serale.dart#L90)|Si rigioca domani alle 21:00|Prossima partita · {data} {ora}|
|[92](../apps/gioco/lib/schermate/torneo_serale.dart#L92)|Apre stasera alle 21:00|Apertura · {data} {ora}|
|[102](../apps/gioco/lib/schermate/torneo_serale.dart#L102)|Ogni sera alle 21:00|Ogni giorno · prossima apertura {data} {ora}|
|[116](../apps/gioco/lib/schermate/torneo_serale.dart#L116)|Una notifica alle 20:50|Avvisami dieci minuti prima|

Il 13 dicembre 2026 alle 21 a Roma sono le 15 a New York e le 5 del 14 a Tokyo. Convertire ogni data da Europe/Rome, anche nelle settimane di cambio d’ora. Se manca la data, indicare esplicitamente «ora di Roma». Per l’avviso facoltativo applicare la finestra 8–22 del destinatario.
