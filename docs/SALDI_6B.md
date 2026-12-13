# Trenta giorni di monete su f94b6e3

Simulazione deterministica da saldo zero. Ogni giorno si sommano il premio ciclico PREMI_ACCESSO di eco/config.js e il minimo tra 600 e il prodotto di vittorie e moneteDiPartita. Poi si tenta un acquisto senza debiti. Nessuna missione, pubblicità o spesa reale. I profili sono ipotesi, non medie osservate.

|Profilo|Vittorie al giorno|Tentativi e indizi|Monete per vittoria|Acquisto giornaliero|Saldo 7|14|21|30|
|---|---:|---|---:|---|---:|---:|---:|---:|
|Medio|4|6 e 3|23|Scudo da 120|114|108|102|65|
|Intenso|40|3 e 2|26|10 gettoni da 200|2990|5980|8970|12785|

Il medio al primo giorno ha 102 e rinuncia allo scudo. Incassa 3.545 e spende 3.480 in 29 acquisti. L’intenso arriva al tetto alla vittoria 24, perde 440 monete potenziali al giorno e accumula comunque 12.785 dopo 30 acquisti. La simulazione misura la disponibilità economica, senza verificare vincoli di inventario.

1. Mostrare le 18 monete mancanti al primo acquisto.
2. Provare uno scudo iniziale agevolato e contare gli acquisti riusciti.
3. Avvisare al raggiungimento delle 600 monete.
4. Simulare un acquisto cosmetico facoltativo ricorrente per i saldi alti.
5. Ripetere con giorni saltati e premi missione prima di cambiare i prezzi.
