# Avventura e minigiochi · Prove di varietà

Dal ramo `codex/allusive-collezione-3d`, confronto con `cb005ce1`. I conteggi descrivono estrazioni riproducibili sul catalogo incluso, con seme 4891 e senza servizi esterni. Non misurano il comportamento delle persone.

| Campione | Prima | Con la rotazione |
|---|---:|---:|
| Intruso, partite di dieci manche che ripetono un tema su 1.000 | 992 | 0 |
| Svela, rivincite con almeno un’immagine della partita precedente su 999 | 620 | 0 |
| Ponte, chiamate alla funzione di vicinanza su 1.000 estrazioni sintetiche | 72.528 | 29.513 |
| Ponte, valutazioni su 250 manche simulate (50 partite) | 12.100 | 11.210 |

**Intruso e Svela.** La prova usa i 14 temi e le 31 immagini riconosciuti dal motore italiano incluso. Simula le scelte, senza assegnare punti o generare risposte. La sessione conserva in memoria fino a nove temi e trenta immagini già mostrate. Se l'utente abbandona dopo la prima immagine, le altre quattro restano disponibili. Con meno di dieci temi o immagini alcuni ritorni sono inevitabili. I dati si azzerano cambiando profilo, lingua o riavviando il gioco.

**Ponte.** Le matrici di prova sono asimmetriche, con 24 parole ciascuna e cache inizialmente vuota per ogni estrazione. A parità di ordine e di candidati le 1.000 coppie concordano con il controllo di riferimento, inclusi i casi senza coppia. La nuova ricerca si ferma al primo collegamento valido anziché valutare una riga completa anche per il secondo lato. Con le stesse 110 parole sintetiche in 50 partite da cinque manche, togliere del tutto la memoria aumentava le valutazioni a 29.609. Per questo la versione finale memorizza il solo confronto con la soglia per ogni coppia già valutata, con un byte per coppia e un limite di 64 KiB di confronti. Con 110 parole la memoria dei confronti occupa 12.100 byte. Al cambio di motore o insieme di parole si azzera. Oltre le 256 parole si usa solo il calcolo su richiesta. Il numero di valutazioni non misura il tempo reale sul dispositivo.

**Catena, Ordina e Ponte.** Le partenze libere, le parole centrali e gli estremi recenti passano in fondo alla scelta. Restano disponibili quando il filtro di giocabilità scarta le alternative. La Catena del giorno resta uguale per tutti. Ordina prova fino a trenta centri distinti prima della selezione di riserva.

## Avventura

I tre mondi gratuiti del catalogo incluso offrono solo due fasce ufficiali, facile e normale. Prima si prendevano i dieci enigmi iniziali ordinati per fascia e identificativo. Ora i nuovi percorsi campionano il tema a intervalli regolari e riservano al boss un candidato della fascia più alta quando il catalogo lo permette. Le tappe 4 e 7 scendono nella graduatoria relativa prima della risalita finale. A parità di fascia si usa la lunghezza della parola italiana come criterio stabile tra le lingue.

| Mondo | Candidati | Tappe facili prima | Tappe facili dopo |
|---|---:|---|---|
| Colazione e cose dolci | 18 | 1, 2 | 1, 4 |
| Verdure e cucina | 12 | 1 | 1 |
| Oggetti di tutti i giorni | 11 | 1, 2, 3, 4 | 1, 2, 4, 7 |

Per *Oggetti di tutti i giorni* le due pause corrispondono a tappe facili. Per *Verdure e cucina* la fascia resta normale dal secondo livello e le risposte italiane alle tappe 4 e 7 sono più brevi delle precedenti. Una risposta corta non è necessariamente più facile da dedurre. La prova copre anche 191 dimensioni di catalogo sintetico, da 10 a 200, e verifica la conservazione di un percorso salvato nelle sei lingue. Le stelle, i criteri di sblocco, la durata del boss e le affinità restano invariati.

## Riproduzione

Il comando va eseguito dalla cartella `apps/gioco` con le dipendenze disponibili.

```sh
flutter test --no-pub -r expanded test/ritmo_mondi_mini_test.dart test/mondi_intruso_lingue_test.dart test/riscontri_minigiochi_test.dart test/coerenza_ponte_test.dart test/accessi_modelli_3d_test.dart
```
