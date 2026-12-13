# Lettura dello schermo su f94b6e3

File sotto apps/gioco/lib/schermate. Priorità per impatto, da confermare nell’albero semantico del dispositivo.

|Priorità|File e riga|Problema|Etichetta proposta|
|---|---|---|---|
|Alta|admin.dart:2637|La X annulla una programmazione senza tooltip|Annulla invio programmato|
|Alta|home.dart:686–695|Il tocco apre il negozio ma il contenuto indica saldo e livello|Apri negozio, mantenendo il saldo|
|Media|admin.dart:2751|onAzioni non espone un tooltip|Azioni sul giocatore|
|Media|admin.dart:239|Freccia priva di tooltip|Indietro|
|Bassa|home.dart:508,518|Avvisi con testo e gesto, ruolo di pulsante implicito|Verificare annuncio di pulsante|

Contrasto WCAG per testo piccolo, soglia 4,5 a 1. Rapporto tra luminanze sRGB linearizzate dopo aver sommato 0,05 a entrambe. In home.dart:1111–1119 il selettore attivo #28183C su #E9C88D raggiunge 10,19. Su kPannello (#221946, tema.dart:14) il livello in home.dart:694 raggiunge 8,10 e il conto alla rovescia in partita.dart:932 raggiunge 6,42. Nessuna insufficienza dimostrata in questo campione. Le ultime due sono simulazioni su fondo uniforme. Ricontrollare sui fondi effettivi, incluso il selettore inattivo trasparente.
