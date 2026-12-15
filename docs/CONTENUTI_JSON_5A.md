# Cataloghi JSON del server e del gioco

Su `main` al commit `8d925c01` ci sono 513 file JSON. L’[indice iniziale](https://github.com/Cindrime/Affinity/blob/afce81ada57c1e5399100e34fddc1e75d5c25540/docs/INDICE_JSON_5A.md) e la [seconda tabella](https://github.com/Cindrime/Affinity/blob/13b9cd1afbe0fbef0979b529b3f7c90466acf3e3/docs/REGOLE_JSON_5A.md) ne elencano 491. Qui si aggiungono gli altri 22. Il censimento include anche file di prova e archivi esterni, che hanno regole proprie.

## Quattro letture già censite

| File | Controllo e comportamento in caso di errore |
|---|---|
| `contenuti/categorie.json` | Versione 1. Conserva le aggiunte approvate e i conteggi, con base vuota. |
| `contenuti/difficolta_analisi.json` | Il [lettore](../test/difficolta_versione_5a.test.mjs) accetta il formato storico e quello con entrambi i campi di versione. Formula e livelli restano invariati. |
| `contenuti/casi-lingue.json` | Per la lista storica il formato 1 è dichiarato in [un indice separato](../eco/formati_contenuti_5a.json). Il server conserva l’ultima copia valida in memoria, se disponibile. |
| `apps/gioco/assets/dati/categorie.json` | Il rapporto di copertura richiede `version` 1. Senza tassonomia usa le categorie esplicite o «Senza categoria». |

Il server accetta anche la chiave storica `versione` nei contenuti scaricati. Se sono presenti entrambe devono coincidere. Per le liste l’indice indica il formato atteso e il lettore controlla la struttura. Il nuovo indice della bozza ha a sua volta `version` 1.

## Due cataloghi storici del server

L’[indice dei formati](../eco/formati_contenuti_5a.json) dichiara la versione 1 per entrambi i file. Il formato originale resta leggibile dagli strumenti che usano direttamente la lista o il dizionario.

| File | Controllo e comportamento in caso di errore |
|---|---|
| [Revisione editoriale](../eco/revisione_catalogo.json) | Servono tutti i 39 identificativi previsti, senza ripetizioni, con indizi e destinazioni validi. Se il controllo fallisce, il server risponde con 503 prima di scrivere. Una revisione già applicata rimane tale. |
| [Lessico dei rivali](../eco/lessico_rivali.json) | Il dizionario deve contenere parole e definizioni non vuote. Se è incompatibile, il rivale usa il metodo ordinario per formulare ipotesi. |

[Controlli](../eco/cataloghi_storici_5a.js) · [Prove](../test/cataloghi_storici_5a.test.mjs)

## Legami editoriali e primi giorni

I [legami editoriali](../eco/legami_editoriali.json) dichiarano il formato 1. I lettori [Python](../strumenti/legami_editoriali_5a.py) e [JavaScript](../strumenti/legami_editoriali_5a.mjs) controllano la versione prima di preparare gli archivi. Python controlla i gruppi di parole e i punteggi. JavaScript verifica che ogni pista abbia una nota e una relazione di destinazione. Un errore interrompe la preparazione prima della scrittura.

La [sequenza dei primi giorni](../eco/crescita_primi_giorni.v1.json) resta spenta. Il [test della configurazione](../test/crescita_primi_giorni.test.mjs) controlla che `version` e `versione` valgano 1, poi verifica le tre tappe, il premio e i testi nelle sei lingue. Questo file è usato solo nei test.

## Frasi dei coach

Il [motore](../packages/motore_gioco/lib/src/coach.dart) accetta le correzioni storiche senza versione. Se una correzione dichiara un formato diverso da 1 o se `version` e `versione` non coincidono, conserva le frasi incluse. Anche una lista di sole frasi vuote lascia intatte le precedenti. [Prove sulle correzioni](../packages/motore_gioco/test/versioni_coach_5a_test.dart)

## Categorie sul telefono

Il [lettore](../apps/gioco/lib/servizi/catalogo_categorie_5a.dart) controlla l’intero elenco prima di aggiungere le sottocategorie. Un aggiornamento errato lascia invariata la copia precedente. I nuovi salvataggi hanno `version` 1. Restano leggibili la vecchia copia locale con la sola tassonomia e le risposte storiche del server con `versione` 1 o con i conteggi e le sole aggiunte approvate.

[Prove dei lettori](../apps/gioco/test/catalogo_categorie_5a_test.dart) · [Confronto fra app e server](../test/categorie_versione_5a.test.mjs)

## Stagioni

Il [lettore del gioco](../apps/gioco/lib/servizi/stagioni.dart) aggiorna data iniziale, durata e storie insieme. Richiede una data di calendario valida, un numero intero positivo di giorni e storie con capitoli leggibili. Se il caricamento fallisce, conserva l’ultimo calendario valido. Al primo avvio mantiene i valori iniziali di 28 giorni e nessuna storia. [Prove con dati reali e casi di errore](../apps/gioco/test/catalogo_stagioni_5a_test.dart).

## Plurali, sinonimi e temi

L’[indice del gioco](../apps/gioco/assets/dati/versioni_cataloghi.json) e la voce del singolo file devono indicare il formato 1. Se compare anche `versione`, deve coincidere con `version`. Il motore richiede due parole per ogni coppia singolare/plurale e almeno una parola per ogni gruppo di sinonimi. Un dato obbligatorio non valido interrompe il caricamento con un errore di formato. Per i temi facoltativi il gioco scarta soltanto le voci prive di parola o titolo valido.

[Prove del motore](../packages/motore_gioco/test/lessico_versioni_5a_test.dart) · [Prove su indice e temi](../apps/gioco/test/indice_cataloghi_5a_test.dart)

## Catalogo principale

| File | Controllo sul server |
|---|---|
| [Enigmi](../apps/gioco/assets/dati/enigmi.json) | Formato 1, identificativi univoci, soluzioni, forme e cinque indizi. Gli identificativi usati in Solo, Classica, Classificata, Weekend ed espansioni devono esistere nel catalogo. |

Se manca il campo `version`, il server registra un avviso e consulta l’[indice](../apps/gioco/assets/dati/versioni_cataloghi.json). Una versione esplicita incompatibile, l’assenza di entrambe le versioni o un controllo strutturale fallito bloccano l’avvio del server. Il catalogo è indispensabile per scegliere gli enigmi e salvare i progressi. La pagina di stato continua a mostrare l’impronta del contenuto.

[Controlli](../eco/catalogo_base_5a.js) · [Prove](../test/catalogo_base_5a.test.mjs)

## Traduzioni degli enigmi e termini dei rivali

Il [motore Dart](../packages/motore_gioco/lib/src/catalogo.dart) rifiuta versioni esplicite diverse da 1, anche se solo uno dei campi `version` e `versione` è errato. Se il file delle traduzioni è illeggibile, gli enigmi restano giocabili in italiano. Se manca una voce o è malformata, il limite vale solo per quell’enigma. Le traduzioni non possono sostituire ID, soluzione o indizi italiani. I [test del catalogo](../packages/motore_gioco/test/catalogo_versioni_5a_test.dart) verificano anche i dati distribuiti.

| File | Controllo al caricamento sul server |
|---|---|
| [Traduzioni](../apps/gioco/assets/dati/enigmi_lingue.json) | L’[indice condiviso](../apps/gioco/assets/dati/versioni_cataloghi.json) deve dichiarare il formato 1. Per ogni enigma si verificano la lingua di destinazione, le risposte accettate e i cinque indizi nelle cinque traduzioni. |
| [Relazioni](../apps/gioco/assets/dati/relazioni.json) | L’[indice del server](../eco/formati_contenuti_5a.json) deve dichiarare il formato 1. Servono termini non vuoti e valori interi da 0 a 100. In caso di errore i rivali non usano questi termini aggiuntivi. |

Una scheda tradotta non valida resta disponibile solo in italiano. Con un indice incompatibile il server usa i testi italiani e conserva le cinque esclusioni dal gioco internazionale del catalogo attuale. Se cambiano gli enigmi riservati all’italiano, aggiornare anche la lista di riserva nei [controlli](../eco/dati_enigmi_5a.js). Le [prove](../test/dati_enigmi_5a.test.mjs) confrontano la lista con il catalogo.

## Raccolte Detective

Il campo `version` indica il formato del file. Il campo `versione` di ogni episodio indica la revisione editoriale. La pagina di stato continua a distinguere i contenuti tramite la loro impronta.

| File | Controlli per il formato 1 |
|---|---|
| [L’eredità del Corvo](../eco/saghe/eredita-del-corvo.json) | Cinque episodi consecutivi con revisione intera positiva. |
| [Misteri](../eco/saghe/misteri-dicembre.json) | Due episodi consecutivi di tipo mistero con revisione intera positiva. |

Per ciascun episodio servono titoli e lo stesso numero di capitoli nelle sei lingue. Se questi controlli falliscono, il pannello salta l’importazione automatica dell’intera raccolta interessata. I casi salvati restano intatti. Per estendere una raccolta va aggiornato anche il numero previsto nei [controlli](../eco/saghe_versionate_5a.js). [Prove](../test/saghe_versionate_5a.test.mjs)

## Ripristino del calendario

Il ripristino usa la stessa base del pannello. Il calendario deve indicare `versione` 1 e, se presente, `version` 1. Se la versione o i campi necessari sono incompatibili, il server risponde con 503 senza modificare le bozze o svuotare la cache. Se il calendario è valido, il ripristino disattiva gli eventi conservandone i dati. [Prove sul ripristino](../test/ripristino_eventi_5a.test.mjs)

## Rigenerare le categorie e le difficoltà

I [due strumenti](../strumenti/catalogo_enigmi_5a.py) accettano il catalogo con `version` 1. Se il campo manca, cercano la versione di `enigmi.json` in `versioni_cataloghi.json` nella stessa cartella. Se i dati sono incompatibili, si fermano prima di aprire il file di uscita. I risultati conservano sia `version` sia `versione`.

Scrivere prima in una cartella temporanea. Le 390 classificazioni per categoria restano identiche. Con i vettori attuali da 150 dimensioni, 119 livelli iniziali di difficoltà differiscono dai valori in `contenuti/difficolta_analisi.json`. La formula resta invariata. Confrontare i risultati prima di sostituire il catalogo. [Prove con Python e NumPy](../test/test_catalogo_enigmi_5a.py)

## Manifesto generato per il download delle percentuali

Il file `affinita-archivio.json` viene generato dai dati binari e resta fuori dal conteggio dei file sorgente. `version` e `formato` indicano lo schema 1. La chiave `versione` identifica il contenuto scaricabile. Per i manifesti precedenti il server accetta il solo `formato` 1 e registra un avviso.

Prima di consentire il download, il server verifica la descrizione delle due parti e dei motivi, la somma delle dimensioni e il formato dei codici CRC. Il confronto dei CRC con i byte ricevuti resta all’app. Un manifesto incompatibile produce una risposta 503 e consente un nuovo tentativo. [Prove di compatibilità e ripristino](../test/manifesto_archivio_5a.test.mjs)

## File aggiunti dal censimento precedente

| File | Controllo |
|---|---|
| [`apps/gioco/assets/dati/coach_frasi.json`](../apps/gioco/assets/dati/coach_frasi.json) | Applicazione, versione 1 |
| [`apps/gioco/assets/dati/versioni_cataloghi.json`](../apps/gioco/assets/dati/versioni_cataloghi.json) | Applicazione, versione 1 |
| [`apps/gioco/test/dati/imbuto_prova.json`](../apps/gioco/test/dati/imbuto_prova.json) | Dati di prova |
| [`eco/allarme_errori_5a.json`](../eco/allarme_errori_5a.json) | Server, versione 1 e struttura |
| [`eco/annuncio_5a.json`](../eco/annuncio_5a.json) | Server, versione 1 e struttura |
| [`eco/bonus_orario_5a.json`](../eco/bonus_orario_5a.json) | Server, versione 1 e struttura |
| [`eco/cache_pubblica.json`](../eco/cache_pubblica.json) | Server, versione 1 e struttura |
| [`eco/caso_settimana_5a.json`](../eco/caso_settimana_5a.json) | Server, versione 1 e struttura |
| [`eco/categorie_pareri_5a.json`](../eco/categorie_pareri_5a.json) | Server, versione 1 e struttura |
| [`eco/consigli_5a.json`](../eco/consigli_5a.json) | Server, versione 1 e struttura |
| [`eco/copertura_enigmi_5a.json`](../eco/copertura_enigmi_5a.json) | Server, versione 1 e struttura |
| [`eco/filtro_nick_5a.json`](../eco/filtro_nick_5a.json) | Server, versione 1 e struttura |
| [`eco/frase_giorno_5a.json`](../eco/frase_giorno_5a.json) | Server, versione 1 e struttura |
| [`eco/limite_amici_5a.json`](../eco/limite_amici_5a.json) | Server, versione 1 e struttura |
| [`eco/limite_club_5a.json`](../eco/limite_club_5a.json) | Server, versione 1 e struttura |
| [`eco/novita_app_5a.json`](../eco/novita_app_5a.json) | Server, versione 1 e struttura |
| [`eco/promemoria_daily_5a.json`](../eco/promemoria_daily_5a.json) | Server, versione 1 e struttura |
| [`eco/promemoria_ospite_5a.json`](../eco/promemoria_ospite_5a.json) | Server, versione 1 e struttura |
| [`eco/reazioni_sfide_5a.json`](../eco/reazioni_sfide_5a.json) | Server, versione 1 e struttura |
| [`eco/sola_lettura_5a.json`](../eco/sola_lettura_5a.json) | Server, versione 1 e struttura |
| [`eco/stato_profilo_5a.json`](../eco/stato_profilo_5a.json) | Server, versione 1 e struttura |
| [`eco/traguardi_posta_5a.json`](../eco/traguardi_posta_5a.json) | Server, versione 1 e struttura |

[Prove sui contenuti](../test/contenuti_versionati_5a.test.mjs) · [Prove sui 19 cataloghi del server](../test/cataloghi_lotti_5a.test.mjs) · [Lettore del gioco](../apps/gioco/lib/servizi/versione_catalogo.dart)

## Dati usati solo nelle prove

Questi tre file non hanno un lettore in produzione. Una versione diversa da 1 o assente fa fallire la prova indicata. Il gioco non carica questi dati e non richiede un valore di ripiego.

| File | Prova e contenuto verificato |
|---|---|
| [`eco/errori_client_5a.json`](../eco/errori_client_5a.json) | [Rete e server](../test/errori_client_5a.test.mjs), sei lingue, massimo 80 caratteri |
| [`eco/messaggi_sistema_5a.json`](../eco/messaggi_sistema_5a.json) | [Tre messaggi](../test/messaggi_sistema_5a.test.mjs), sei lingue, massimo 90 caratteri |
| [`test/esempi6.json`](../test/esempi6.json) | [Giocatore di prova](../test/r15_6a.test.mjs), eventi, badge e soglia della serie |
