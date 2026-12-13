# Stati senza messaggio su f94b6e3

Le [20 proposte in sei lingue](MESSAGGI_6B.csv) restano la base. Percorsi relativi ad apps/gioco/lib/schermate. Nessuna modifica all’app.

|Punto|Condizione|Proposta|
|---|---|---|
|avventura_espansione.dart:343–348|Memorie assenti, caricamento e errore senza dati mostrano lo stesso spazio vuoto|Mostrare l’invito solo a caricamento riuscito. Dare un nuovo tentativo in caso di errore.|
|home.dart:427–428|Lo stream dei link ignora gli errori|Avvisare solo se l’utente ha tentato di aprire un link.|
|espansioni.dart:237–246|Un enigma illeggibile viene scartato|Se il pacchetto risulta incompleto, distinguere un dato illeggibile da una lingua indisponibile.|

|it|en|es|fr|de|pt-BR|
|---|---|---|---|---|---|
|Completa un’avventura per vedere il primo ricordo.|Finish an adventure to see your first memory.|Completa una aventura para ver tu primer recuerdo.|Termine une aventure pour voir ton premier souvenir.|Schließe ein Abenteuer ab, um deine erste Erinnerung zu sehen.|Conclua uma aventura para ver sua primeira lembrança.|
|Ricordi non caricati. Riprova.|Couldn’t load memories. Try again.|No se cargaron los recuerdos. Vuelve a intentarlo.|Souvenirs indisponibles. Réessaie.|Erinnerungen nicht geladen. Versuche es erneut.|Não foi possível carregar as lembranças. Tente de novo.|
|Impossibile aprire il link. Riprova.|Couldn’t open the link. Try again.|No se pudo abrir el enlace. Inténtalo de nuevo.|Impossible d’ouvrir le lien. Réessaie.|Link konnte nicht geöffnet werden. Versuche es erneut.|Não foi possível abrir o link. Tente de novo.|
|Alcuni enigmi non sono disponibili.|Some puzzles are unavailable.|Algunos enigmas no están disponibles.|Certaines énigmes sont indisponibles.|Einige Rätsel sind nicht verfügbar.|Alguns enigmas estão indisponíveis.|

Non aggiungere avvisi duplicati in lega.dart:80, profilo.dart:325 e ruota.dart:105, dove il messaggio è già previsto.
