# Badge e contatori

[Catalogo attuale](../apps/gioco/lib/servizi/premi.dart#L113) · [Proposta #192](https://github.com/Cindrime/Affinity/blob/379969506ed30bbfaec945e3ac878541cb9ee3d5/apps/gioco/lib/widget/collezione.dart#L219) · [Soglie server](../eco/badge_6a.json#L1)

I badge Studio da badge_001 a badge_030 e da badge_031 a badge_100 si ottengono automaticamente con gli enigmi risolti. Nessun contatore mancante. Per esempio, il primo richiede una soluzione e il trentesimo 4.000. Gli emblemi aggiunti dal pannello dipendono dal catalogo pubblicato.

## I 38 badge proposti nella #192

Ogni riga con quattro numeri elenca bronzo, argento, oro e leggendario in ordine. La seconda colonna descrive la proposta prima di questa modifica. Per vedere i nuovi badge serve un'app con il relativo catalogo.

|Badge|Oggi nella proposta|Misura e soglie|
|---|---|---|
|Parole|Automatico|Vittorie 50, 250, 1.000, 5.000|
|Daily|Automatico|Giorni distinti 10, 50, 150, 365. Verificare la durata dello storico locale|
|Detective|Regali|Casi risolti 1, 5, 15, 40|
|Party|Regali|Vittorie 5, 25, 100, 300|
|Amici|Regali|Sfide giocate 3, 15, 50, 150|
|Tornei|Regali|Partecipazioni 1, 10, 30, 100|
|Poliglotta|Regali|Lingue con soluzione verificata in lega 2, 3, 4, 6|
|Veterano|Regali|Primo anniversario dell'iscrizione|
|Nottambulo|Regali|Manca l'ora locale della soluzione|
|Velocista|Regali|Manca il miglior tempo verificato sotto 20 secondi|
|Cercatore|Regali|Manca la scoperta di una parola segreta|
|Narratore|Regali|Manca la storia completata|
|Costellazioni|Regali|Mancano 5 costellazioni complete|
|Creatore|Regali|Manca il collegamento fra approvazione e autore|
|Collezionista|Regali|Manca il totale di 50 premi diversi|
|Anima gentile|Regali|Manca il totale di 10 regali inviati|
|Fondatore|Regali|Manca lo storico della fondazione di un club|

## Come provarli

Apri Account → Badge automatici. L'anteprima legge i dati disponibili e scarta badge posseduti, inviati o in coda. Non ricostruisce partite senza storico. L'interruttore parte spento. Accendendolo si premiano solo le nuove soglie. Per esempio, la quinta vittoria Party dà bronzo. Se la posta è piena il premio aspetta il prossimo aggiornamento utile.

I contatori separano stanze finite e vinte, amici aggiunti e sfide, gare giocate e podi. Per serale e weekend conta il primo risultato, per gli altri tornei la classifica finale dei giocatori reali. Primo accesso osservato, anniversario e record di serie non richiedono una migrazione.

Detective distingue chiusi e risolti. Il [telefono](../apps/gioco/lib/schermate/detective.dart#L374) conserva oggi i casi in locale. Serve inviare nel salvataggio nativa.casiDetective gli esiti con id come caso-1 e risolto vero o falso. Il dato è dichiarato dal client. Tenere spento finché non sarà verificato. Gli altri nove speciali rimangono in Regali.
