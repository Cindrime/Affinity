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

## Rientro e notifiche

Entrambi i file richiedono la versione numerica 1 e un valore booleano per `attivo`. In caso di errore il pannello nasconde solo il comando interessato e la sua pagina amministrativa risponde con 503. Le impostazioni salvate restano intatte.

- [Bentornato](../eco/bentornato.json) richiede da 1 a 365 giorni interi e un saluto non vuoto in ciascuna delle sei lingue. Con dati incompatibili il server salta il saluto e lascia invariata la data del rientro.
- [Silenzio notturno](../eco/silenzio.json) richiede la fascia indicata nel pannello. Se il file è incompatibile, chi ha già attivato il filtro nella versione 1 mantiene la protezione. Gli invii sono consentiti dalle 8 locali fino alle 22 escluse e i dispositivi senza fuso valido vengono saltati. Senza attivazione il filtro resta spento.

[Controlli](../eco/config_giocatori_5a.js) · [Prove](../test/config_giocatori_5a.test.mjs)

## Limiti giornalieri e recupero password

Il server usa le stesse regole per i file, le impostazioni salvate e le modifiche dal pannello. Entrambi i file richiedono la versione numerica 1 e un valore booleano per `attivo`.

- [Limiti giornalieri](../eco/limiti_scritture.json) ammette da 1 a 100 azioni per ciascuna categoria, in numeri interi.
- [Recupero password](../eco/tentativi_recupero.json) ammette da 1 a 50 errori all’ora e da 1 a 900 secondi di attesa iniziale, in numeri interi.

Se un file è incompatibile, il pannello nasconde il relativo comando e la pagina amministrativa restituisce 503 dopo l’autenticazione. Il server continua a usare le impostazioni valide già salvate. In loro assenza i limiti aggiuntivi restano spenti come nella configurazione iniziale. Restano in vigore i controlli ordinari.

[Controlli](../eco/limiti_versionati_5a.js) · [Prove](../test/limiti_versionati_5a.test.mjs)

## Avvisi dell’app

I due file richiedono la versione numerica 1, un valore booleano per `attivo` e testi non vuoti in tutte e sei le lingue.

| File | Controllo |
|---|---|
| [Manutenzione](../eco/manutenzione.json) | Inizio e fine in UTC con date reali e fine successiva all’inizio. A funzione spenta possono essere entrambi nulli. |
| [Versione minima](../eco/versione_minima.json) | Tre numeri separati da punti, come `1.2.3`. A funzione spenta la versione può essere nulla. |

Se un file è incompatibile, il server registra il nome del file e usa una copia dei testi originali. Senza impostazioni salvate l’avviso resta spento. Una manutenzione già programmata e un avviso di aggiornamento già configurato continuano a funzionare. Il pannello permette ancora di disattivarli.

[Controlli e testi di riserva](../eco/avvisi_versionati_5a.js) · [Prove](../test/avvisi_versionati_5a.test.mjs)

## Sessioni, richieste e funzioni pubbliche

Il server controlla la versione numerica 1 e registra il nome di ogni file incompatibile quando lo carica.

| File | Controllo | Se il file è incompatibile |
|---|---|---|
| [Durata sessioni](../eco/durata_sessioni.json) | Da 1 a 30 giorni interi | Vale la durata valida salvata nel pannello, altrimenti 30 giorni. |
| [Dimensione richiesta](../eco/dimensione_corpo.json) | Numero intero positivo di byte rappresentabile esattamente | Il limite resta 4 MiB. |
| [Lunghezza testi](../eco/lunghezze.json) | Tutte le nove rotte e i rispettivi campi della versione 1, con limiti interi positivi | Restano i limiti originali, per esempio 16 caratteri per il soprannome. |
| [Funzioni pubbliche](../eco/interruttori_pubblici.json) | Esattamente le 19 chiavi pubbliche previste, senza duplicati | La richiesta restituisce 503 senza pubblicare chiavi. |

Per aggiungere campi o funzioni pubbliche occorre aggiornare anche le liste nei [controlli](../eco/regole_api_5a.js) e le [prove](../test/regole_api_5a.test.mjs).

## Nomi e dati temporanei

| File | Controllo nella versione 1 | Se il file è incompatibile |
|---|---|---|
| [Nomi](../eco/nomi6.json) | Limite intero da 1 a 24 caratteri. Ogni lingua ha un elenco non vuoto di parole nella forma usata dal filtro. | Il filtro usa le sei liste originali e il limite di 24 caratteri. |
| [Pulizia](../eco/pulizia_5a.json) | Attivazione booleana, almeno 3 minuti per gli inviti e almeno un giorno per le impronte delle sessioni. Le durate intere devono essere rappresentabili in millisecondi senza perdita di precisione. | Solo anteprima con soglie di 3 minuti e 30 giorni. Nessuna cancellazione. |

La pulizia richiede anche una richiesta esplicita e una soglia per le impronte almeno pari alla durata della sessione. [Controlli](../eco/regole_profilo_5a.js) · [Prove](../test/regole_profilo_5a.test.mjs)

## Qualificazioni

| File | Controllo nella versione 1 | Se il file è incompatibile |
|---|---|---|
| [Stati delle fasce](../eco/stati_fasce.json) | Il campo `messaggi` è booleano. Ognuna delle sei lingue ha tre testi. Solo il conto alla rovescia contiene `{n}`, una volta. | Il server registra il nome del file e omette i messaggi facoltativi in tutte le lingue. Le fasce, gli orari e la scelta del giocatore restano invariati. |

[Controlli](../eco/testi_fasce_5a.js) · [Prove sui file incompatibili](../test/testi_fasce_5a.test.mjs) · [Prove su orari e lingue](../test/stati_fasce_5a.test.mjs)

I controlli riguardano i dati già decodificati. Un file mancante o con sintassi JSON invalida può impedire l’importazione del modulo prima che questi controlli vengano eseguiti.

[Controlli del server](../eco/formati_lotti_56_5a.js) · [Prove sui tre cataloghi](../test/cataloghi_lotti_56_5a.test.mjs)
