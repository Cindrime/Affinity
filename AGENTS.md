# Regole per chi lavora su questa repo (Codex, Claude e altri)

## ⚠️ REGOLA NUMERO 1: OGNI LAVORO INIZIATO SI FINISCE

**OGNI COMPITO INIZIATO SI FINISCE E SI COLLEGA FINO A QUANDO FUNZIONA DAVVERO NEL GIOCO. MAI A METÀ.**
Non basta «preparato», «in bozza» o «pronto altrove»: il lavoro è finito solo quando il giocatore
(o l'admin) lo vede e lo usa nell'app o sul server. Tutto quello che si fa entra in una build: non resta niente fuori.

- **Interruttori:** ogni funzione nuova che si accende o si spegne ha la sua voce in `eco/interruttori.js`,
  così compare nel pannello admin (Impostazioni › Interruttori) con nome, descrizione e stato.
  Dettagli e inventario: [docs/INTERRUTTORI.md](docs/INTERRUTTORI.md).
- **Logo di Allusive:** il logo è la «A» di Allusive (`apps/gioco/assets/grafica/marchio/segno.svg`,
  `a_allusive.png`, icona app `assets/grafica/sigillo_affinity.png`). È una regola fissa di Andrei (13/12/2026):
  non si sostituisce MAI con un altro simbolo (orbe, stella, ecc.), al massimo si migliora la stessa A.
  Vale per icona dell'app, schermata di avvio, logo dentro il gioco e anteprima delle condivisioni.
- **Nome della guida:** si chiama **Mira** (decisione di Andrei, 26/12/2026). «Surrexi» non compare più in nessun testo,
  immagine o voce che il giocatore o l'admin può vedere. Restano solo i nomi tecnici (`/api/surrexi-giocatori`,
  `cfg:surrexi-giocatori`, `surrexi.webp`, classi e file): non si rinominano, romperebbero app installate e dati salvati.

## Continuità del lavoro su Allusive

Prima di proporre o iniziare migliorie ad Allusive, consulta [il registro del progetto](docs/REGISTRO_ALLUSIVE.md) e confrontalo con il codice e i commit successivi sul ramo di lavoro. Evita di riproporre interventi conclusi, già discussi o rinviati. Per riaprire un argomento indica il nuovo caso concreto o la richiesta del proprietario.

Quando lavori su Allusive aggiorna il registro nello stesso ramo. Distingui le idee dai lavori eseguiti, annota le verifiche e i limiti e aggiorna le voci esistenti quando cambiano stato. Indica un rilascio solo se verificato.
