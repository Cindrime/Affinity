# Allusive · Universo

Galleria e guida alla prova del ramo `codex/allusive-universo`, basato su `6cda950f`. Le immagini provengono dai widget Flutter con profili di prova. Il tabellone TV è la pagina Party in Chromium locale. Non sono fotografie di un telefono o di un televisore fisico. I contenuti del ramo non sono distribuiti.

## Il cielo del giocatore

| Home Celestial | Ultima parola di Solo | Rotta della partita |
| --- | --- | --- |
| [![Home con figure nel vetro](sfera.png)](sfera.png) | [![La stanza illuminata](prologo.png)](prologo.png) | [![Esito con i tentativi e la figura del tema](esito.png)](esito.png) |

**Solo.** Dopo ogni risposta corretta compare una parte del racconto. L'oggetto appare solo se il relativo passo è stato completato. Nella Raccolta, il libro in alto permette di sfogliare i capitoli raggiunti anche con un profilo esistente. Una prima partita introduttiva estranea ai dieci enigmi rimane indipendente. La cerimonia di sblocco continua a usare le orbite originali.

**Sfera.** Nel vetro compaiono le prime 25 luci. Le soglie di 25, 100, 250, 500 e 1.000 parole distinte aggiungono polvere stellare, nebulosa, orbita, pianeti e spirale. Le ultime tre figure premiate accompagnano il tasto Gioca. Il disegno è statico e separato dal movimento delle comete. Nessun tocco aggiuntivo per iniziare.

**Risultato.** Le tappe mantengono le didascalie. Le altezze usano le percentuali della partita e i punti intermedi rappresentano i tentativi fra due tappe. La soluzione raggiunge la posizione che occupa nella Raccolta. Gli accenti visivi distinguono l'ultimo secondo, un miglior tempo nello storico locale per lo stesso enigma e modo, il primo tentativo, il recupero da un inizio freddo e una vittoria dopo almeno otto tentativi. I premi non cambiano.

| Le tue stelle | Il Faro | Incontro con il Galeone |
| --- | --- | --- |
| [![La mappa dei temi](personale.png)](personale.png) | [![Stelle accese dal giocatore](faro.png)](faro.png) | [![Una storia tra due figure](incontro.png)](incontro.png) |

**Raccolta → Per tema.** Le 25 figure del catalogo hanno tratti e colori propri. Per altri temi è prevista la Stella polare. Nel Faro, per esempio, la candela accende il fascio e la marea solleva le onde. Toccare una stella conquistata o il suo nome per leggere il ricordo. Le pagine contengono al massimo 32 stelle. Una parola ritirata rimane nel diario senza ostacolare il completamento. I premi restano riservati ai temi idonei, esclusi Varie e gruppi di meno di tre parole.

**Incontri.** Completare entrambe le figure di una coppia per leggere la sua storia. Le coppie sono Faro e Galeone, Lira e Cuore alato, Drago dei ghiacci e Cittadella. L'incontro resta consultabile dopo la consegna dei titoli anche se il catalogo cresce.

## Detective, Avventura e musica

| Tavolo delle indagini | Mondo di Avventura |
| --- | --- |
| [![Tavolo con collegamenti e appunti](detective.png)](detective.png) | [![Sentiero illustrato](avventura.png)](avventura.png) |

**Detective.** Dopo avere sbloccato i primi indizi, aprire il tavolo, scegliere un sospettato e toccare una prova per aggiungere o togliere il filo. La matita apre una nota. Collegamenti e ipotesi sono nel segnalibro locale del profilo durante il caso. *La caduta del Corvo*, primo episodio di *L’eredità del Corvo*, ha anche due deduzioni specifiche e una verifica finale. La ricostruzione interviene solo se l'episodio e le prove sono compatibili. Gli altri casi mantengono il proprio finale.

**Avventura.** Il sentiero cambia paesaggio in base al tema, la luna porta la sua incisione e la riva si illumina con le tappe. Superato il boss arriva l'alba. Nessun ciclo continuo di rendering per il paesaggio.

**Musica.** Con la musica attiva provare una partita, un indizio, più tentativi senza miglioramento e poi un progresso. Nel Lampo ascoltare gli ultimi 20, 12 e 5 secondi. Il gioco regola le basi che già possiede. Una base remota singola si adatta con il volume. Non sono richiesti servizi vocali, tracce nuove o chiamate generative.

## Le partite insieme

| Duello | Party sul telefono | Evoluzione dell'osservatorio |
| --- | --- | --- |
| [![Le due scie su dati simulati](replay.png)](replay.png) | [![Un momento prima del podio](party.png)](party.png) | [![Tre stadi del widget Club e una figura, affiancati per confronto](club.png)](club.png) |

**Duelli e 2 contro 2.** Con due giocatori reali e almeno due miglioramenti registrati, aprire il replay dal risultato confermato. Vengono usati solo tempi relativi e record numerici. Il replay manca se la traccia è incompleta o se il server è precedente. In modalità Eco i passaggi si percorrono manualmente. Nelle stanze di squadra il riepilogo usa solo contributi coerenti con il risultato del round.

**Club.** Per provare l'osservatorio risolvere l'enigma del club. Il conteggio considera una soluzione verificata per socio e giorno, comprese le settimane incomplete. Le soglie sono 0, 4, 15, 50 e 150 contributi. La cattura riunisce tre stadi dello stesso widget con progressi simulati.

**Party.** Il gioco sceglie fino a tre episodi diversi emersi nella serata. Provare una Telepatia con tre persone che danno la stessa risposta e una quarta che si distingue. Il finale si può saltare. Sulla TV il comando del conduttore porta tutti al podio. L'asta a squadre conserva la sua regia dedicata.

[![Tabellone Party con quattro partecipanti di prova](party-tv.png)](party-tv.png)

## Integrazione e verifica

Il codice dell'app è in `apps/gioco`. Per una verifica condivisa del replay, dei progressi del Club e del finale TV occorrono anche il worker, i moduli `eco` e la pagina `party` dello stesso ramo in un ambiente di prova. La sola app non aggiorna i servizi. I vecchi dati non richiedono riscritture.

Le dieci voci registrate in `eco/interruttori.js` sono `atlante_illustrato`, `prologo_solo`, `sfera_evolutiva`, `vittorie_astrali`, `tavolo_indagini`, `mondi_vivi`, `musica_dinamica`, `replay_sfide`, `momenti_party` e `osservatorio_club`. Nessun valore è stato cambiato da remoto.

Le verifiche automatiche coprono dispositivi simulati, dati di catalogo e partite locali. Prima di distribuire serve una prova di suono, temperatura e interazioni su dispositivi fisici. Le immagini qui sono per revisione interna e contengono soluzioni del percorso Solo.

## Simulazione di trenta giorni

Il test locale [maratona_catalogo_test.dart](../../apps/gioco/test/maratona_catalogo_test.dart) ha eseguito 20 partite al giorno, di cui una Daily, per 30 giorni su tre profili in ciascuna delle sei lingue. Sono **10.800 partite simulate** con seme deterministico. Il test usa i modelli locali e rilegge i progressi salvati a fine giornata. Non misura il traffico o la disponibilità in produzione.

Ogni cella indica gli enigmi distinti incontrati sulle disponibilità del profilo di prova. Il terzo scenario include ipoteticamente le schede approvate disponibili in locale.

| Lingua | Categorie | Per te | Con approvati |
| --- | ---: | ---: | ---: |
| IT | 108/110 | 110/110 | 444/444 |
| EN | 108/110 | 110/110 | 439/439 |
| ES | 108/110 | 110/110 | 435/435 |
| FR | 108/110 | 110/110 | 436/436 |
| PT | 108/110 | 110/110 | 439/439 |
| DE | 108/110 | 110/110 | 438/438 |

In «Per te» al settimo giorno si ripete una sola volta di seguito l'ultimo enigma ancora da risolvere, in tutte le lingue con lo stesso seme. Nessuna ripetizione consecutiva nelle altre due simulazioni. Questa preferenza per una parola ancora da risolvere è rimasta invariata.

Le eccezioni note nel test di copertura sono *arc-en-ciel* (FR), *arco-íris* e *guarda-chuva* (PT). Per queste tre soluzioni la prova locale non ha trovato una percentuale per i tentativi alternativi. Nessun cambiamento ai dati o al calcolo di Mira.
