# Cataloghi della sfida, della posta e dei temi Daily

I tre cataloghi presenti su `main` al commit `3b98f0be` usano la versione numerica 1. Il server controlla ogni catalogo separatamente dopo la lettura del JSON. Un errore genera un avviso con il nome del file, senza riportare i testi.

| File | Controllo | Se i dati sono incompatibili |
|---|---|---|
| [Sfide giornaliere](../eco/sfide_giorno_5a.json) | Sei lingue nell’ordine previsto, sei istruzioni, 60 soluzioni diverse per lingua. Dopo la prima lettera devono restare almeno due lettere diverse. | La richiesta e la risposta alla sfida ricevono HTTP 503. Il server non assegna monete. |
| [Benvenuto](../eco/benvenuto_posta_5a.json) | Un saluto non vuoto per ogni lingua. | Nessun invio. Il saluto resta da consegnare. |
| [Serie Daily](../eco/serie_rischio_5a.json) | Sei messaggi e un’ora intera da 0 a 23 nel fuso di Roma. | Nessun invio. Il promemoria del giorno resta disponibile se il catalogo torna valido in tempo. |

## Temi settimanali del Daily

Il [catalogo dei temi](../eco/temi_settimanali_lingue.json) conserva le sei lingue alla radice e aggiunge `version` 1. Il calendario stabilisce i 16 identificatori. Per una traduzione assente o vuota il server usa il nome italiano dello stesso tema. Se manca anche quello o la versione è incompatibile, mostra «Daily». La scelta degli enigmi rimane invariata. [Prove sui 96 nomi](../test/nomi_temi_5a.test.mjs)

## Calendari dei suggerimenti

Le rotte e il pannello usano la stessa copia verificata dei dati. I tre cataloghi richiedono la versione numerica 1 e un campo `attivo` booleano.

| File | Altri controlli |
|---|---|
| [Parola della settimana](../eco/parola_settimana.json) | Il ciclo inizia di lunedì, contiene almeno una settimana e ha testi in tutte e sei le lingue. |
| [Modalità della settimana](../eco/modalita_settimana.json) | Stessi controlli della parola, con un identificatore per ogni modalità. |
| [Enigma consigliato](../eco/enigma_consigliato.json) | Il numero di giorni senza ripetizioni è un intero non negativo. |

Se un catalogo è incompatibile, il server segnala la funzione come disattivata, il pannello omette il relativo interruttore e la pagina amministrativa risponde con 503. Le impostazioni già salvate restano intatte. [Prove sui calendari](../test/calendari_versionati_5a.test.mjs)

I controlli riguardano i dati già decodificati. Un file mancante o con sintassi JSON invalida può impedire l’importazione del modulo prima che questi controlli vengano eseguiti.

[Controlli del server](../eco/formati_lotti_56_5a.js) · [Prove sui tre cataloghi](../test/cataloghi_lotti_56_5a.test.mjs)
