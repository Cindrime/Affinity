# Regole per gli enigmi di Allusive (approvate da Andrei, 6 dicembre 2026)

Restano valide tutte le regole di prima (scheda madre italiana con 5 fatti, scala di rivelazione,
massimo 18 parole, niente numeri, persone o marche, genere che non tradisce, luoghi e formule solo
dal terzo indizio). Si aggiungono queste.

## 1. Parole più varie
- Partire da `parole_nuove.json`: concetti, emozioni, mestieri, luoghi, natura, cultura.
- In ogni gruppo di enigmi nuovi almeno il 20% deve essere difficile (`hard` o più) e nessuna
  categoria deve superare il 30%.
- Difficile vuol dire parola meno comune o più astratta, non indizi confusi: la scala di rivelazione
  resta la stessa e l'ultimo indizio resta chiaro.

## 2. Indizi con un tocco di gioco
Ogni indizio ha un tipo, nel campo `tipi` della lingua:
- `fatto`: un fatto vero sulla cosa («Si accorcia mentre fa luce»).
- `immagine`: una metafora che parla della cosa, non della parola, e quindi si capisce in ogni lingua
  («Ho più denti di quanti ne usi» per pettine, «Piango quando mi tagli» per cipolla). Sta nella
  scheda madre italiana e si traduce.
- `gioco`: un vero gioco di parole, rima, doppio senso o modo di dire. Non si traduce: ogni lingua
  ne scrive uno suo che punta alla stessa idea, e lo ritraduce in italiano nel campo `ritraduzioni`
  per controllare che il senso torni. Se non torna, l'indizio si riscrive.

Limiti:
- Un gioco di parole sta solo negli indizi 3 e 4, mai nei primi due e mai nel 5: chi non lo coglie
  ha sempre l'ultimo indizio chiaro.
- Al massimo un gioco di parole per enigma. Se una lingua non trova un gioco che regge, usa un'immagine.

## 3. Spiegazione a fine partita
- Campo `spiegazioni` in ogni lingua: una riga per indizio, nella stessa lingua, al massimo ~20 parole,
  che dice perché quell'indizio porta alla parola («La corona era per i petali intorno al centro»).
- Per un gioco di parole, la spiegazione dice qual è il gioco.
- Il gioco le mostra sotto la soluzione, nella sezione «Perché questi indizi?».

## 4. Etichetta: internazionale o locale
- `portata: "internazionale"` se la parola esiste ed è comune in tutte e 6 le lingue
  (IT, EN, ES, PT del Brasile, FR, DE) e gli indizi reggono in ognuna.
- Altrimenti `portata` è il codice dell'unica lingua in cui vale (`it`, `en`, `es`, `pt`, `fr`, `de`)
  e `motivoPortata` spiega in una riga di italiano semplice perché
  («in inglese e tedesco non c'è una parola comune per panettone»).
- Vale per tutte le lingue: «saudade» è `pt`, «Feierabend» è `de`, «churros» è `es`.
- Solo gli internazionali escono in 1v1, tornei e Daily. I locali si giocano in Solo e Infinito,
  nella loro lingua. Andrei può cambiare l'etichetta con un tocco dal pannello admin.

## 5. Temi della settimana
Ogni parola in `parole_nuove.json` ha uno o più `temi` (spazio, cucina, mare, inverno, natale, musica,
arte, sport, corpo, città, viaggio, mestieri, natura, scienza, animali, miti, tecnologia, meteo,
giochi, emozioni). Il Daily li userà per dare un filo alla settimana, legato ai temi stagionali
della home (per esempio «natale» a dicembre).
