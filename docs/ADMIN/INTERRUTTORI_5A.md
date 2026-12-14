# Interruttori di Allusive

**Stato attuale.** Apri la sezione con la chiave abituale del pannello web. I link qui sotto omettono la chiave. La tabella mostra ogni interruttore, il suo effetto e lo stato al momento della lettura. Per cambiare una voce cerca il codice nell’app in **Impostazioni → Interruttori**. Se appare «Non disponibile», riprova prima di intervenire.

[Modalità di gioco](https://cindrime.eu/api/admin?interruttori=gioco) · [Nuovi giocatori e serie](https://cindrime.eu/api/admin?interruttori=giocatori) · [Eventi e tornei](https://cindrime.eu/api/admin?interruttori=eventi) · [Monete, guadagni e pubblicità](https://cindrime.eu/api/admin?interruttori=guadagni) · [Contenuti e SURREXI](https://cindrime.eu/api/admin?interruttori=contenuti) · [Avanzate](https://cindrime.eu/api/admin?interruttori=tecnico)

**Esempi.** Gli stati indicati sotto sono i valori iniziali del [codice di riferimento](https://github.com/Cindrime/Affinity/tree/f94b6e3b). Le impostazioni salvate possono essere diverse.

## Gioco

In [Aspetto del gioco → Regole](../../apps/gioco/lib/schermate/admin.dart#L281) le seguenti funzioni partono **accese**. Ogni voce si può nascondere separatamente.

| Voce | Cosa vede il giocatore |
|---|---|
| Primi passi guidati · Salvaserie | Aiuto alla prima partita · possibilità di recuperare una serie. [Regole per i nuovi giocatori](https://cindrime.eu/api/admin/nuovi) |
| Detective · Avventura · Categorie | Un caso da risolvere · un percorso a tappe · enigmi divisi per tema |
| Lampo · Allenamento · Enigma della settimana | Una partita veloce · una prova per allenarsi · l’enigma scelto per la settimana |
| Al contrario · Filo · Catena | Parte dalla soluzione · cerca il filo comune · collega parole in sequenza |
| Intruso · Ponte · Ordina · Svela | Scarta la parola estranea · trova la parola che collega due estremi · riordina elementi · scopre la soluzione |
| Mappa · Raccolta · Bacheca · Diario | Esplora legami tra parole · consulta gli oggetti ottenuti · legge le novità · apre il diario |

Nel [pannello web](https://cindrime.eu/api/admin) trovi anche questi comandi.

| Sezione | Stato iniziale | Esempio |
|---|---|---|
| [Eventi](https://cindrime.eu/api/admin/eventi) | Spento | Per mostrare un evento accendi sia il calendario sia l’evento nelle date scelte. |
| [Sfida diretta](https://cindrime.eu/api/admin/sfida-diretta) | Spento | Permette all’ospite di passare direttamente alla sfida da un link valido. |
| [Badge](https://cindrime.eu/api/admin/badge) | Spento | Assegna un distintivo quando si raggiunge un traguardo. |
| [Qualificazioni regionali](https://cindrime.eu/api/admin#:~:text=Qualificazioni%20regionali) | Spento | Usa fasce diverse per chi gioca nelle Americhe. |
| [Link di sfida](https://cindrime.eu/api/admin#:~:text=App%20Store) | Acceso | Il pulsante App Store compare se è presente il collegamento. |

## Premi e acquisti

Apri [Surrexi e Shop → Guadagni e pubblicità](../../apps/gioco/lib/schermate/admin.dart#L279). **Guadagni è spento** e blocca pubblicità e acquisti reali anche quando le singole opzioni sono accese.

| Voce | Stato iniziale | Esempio |
|---|---|---|
| Video con premio | Acceso | Un video in negozio dà monete. |
| Indizio · Scudo · Doppio Daily · Ruota | Accesi | Un video offre rispettivamente un indizio fuori dal Daily, uno scudo, il doppio delle monete del Daily vinto o un giro. |
| Annunci tra partite | Spento | Mostra un annuncio dopo più partite. |
| Salta dopo video · Togli pubblicità | Accesi | Salta l’annuncio dopo un video premiato · mostra l’offerta per eliminare gli annunci. |
| [Economia](../../eco/utenti.js#L24) | Scritture spente nel valore di base | Registra un premio nel saldo sul server. Controlla lo stato perché esiste anche un’attivazione automatica iniziale. |
| [Pagamenti](../../eco/pagamenti.js#L210) | Acquisti e ambiente di prova spenti | Abilita acquisti reali o consente di verificare ricevute di prova. |

## Contenuti e avvisi

| Sezione | Stato iniziale | Esempio |
|---|---|---|
| [SURREXI](../../apps/gioco/lib/schermate/admin.dart#L278) | Chat e Plus spenti | Consente una conversazione o l’accesso alle funzioni Plus. |
| [Enigmi](../../apps/gioco/lib/schermate/admin.dart#L1074) · [Casi](../../apps/gioco/lib/schermate/admin.dart#L4600) | Pause spente | Ferma solo i nuovi casi lasciando attiva la produzione di enigmi. |
| [Espansioni](../../apps/gioco/lib/schermate/admin.dart#L277) | Bozze automatiche spente · pubblicazione automatica accesa | Prepara una bozza in automatico o pubblica un pacchetto completo idoneo. |
| [Impostazioni del giocatore](../../apps/gioco/lib/servizi/notifiche.dart#L239) | Avviso serale spento | Ricorda il torneo delle 20:50 di Roma sul telefono. |
