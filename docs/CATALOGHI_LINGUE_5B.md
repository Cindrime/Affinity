# Testi mancanti nei cataloghi locali

Controllo delle chiavi italiane e dei valori non vuoti nelle altre cinque lingue. Sono esclusi i dati remoti. La tabella elenca solo le lacune, senza attribuire una traduzione al ripiego in italiano.

- [Titoli](../apps/gioco/lib/servizi/premi.dart#L212) da t1 a t30. Il modello espone il nome e il livello, senza descrizione separata in nessuna lingua.
- [Badge](../apps/gioco/lib/servizi/premi.dart#L55) da badge_01 a badge_30 e da badge_031 a badge_100. Il requisito è condiviso e varia con la soglia.
- [Missioni del giorno](../apps/gioco/lib/servizi/missioni.dart#L16) e [di stagione](../apps/gioco/lib/servizi/missioni_stagione.dart#L56). Il testo dell’obiettivo fa da descrizione. Tutti gli otto ID giornalieri e i tre stagionali sono privi di un titolo separato per modello.

|ID|Chiave|Lingue mancanti|
|---|---|---|
|Tutti i 141 elementi|Nomi o testi previsti dal modello e requisiti dei badge|Nessuna|
