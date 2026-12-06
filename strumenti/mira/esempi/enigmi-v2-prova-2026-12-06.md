# Enigmi v2: prova pilota su 5 parole in 6 lingue

6 dicembre 2026, prova finita alle 19:53. Programma: `strumenti/mira/enigmi_v2.py` nel ramo `prova/mira-enigmi` di Cindrime/Affinity. I dati completi sono sul pod in `/workspace/allusive/lavoro/`: `enigmi_v2_uscita.json` (tutti i giri), `enigmi_v2_resoconto.md` (resoconto lungo) e `enigmi_v2_uscita_lotto.json` (formato degli enigmi nuovi, passa `controlla_extra.py`).

## In breve

| Parola | Madre IT | EN | ES | PT | FR | DE | Etichetta |
|---|---|---|---|---|---|---|---|
| ombrello | ❌ | – | – | – | – | – | scartata |
| termometro | ❌ | – | – | – | – | – | scartata |
| canguro | ✅ | ❌ | ❌ | ✅ | ✅ | ❌ | da rivedere |
| vulcano | ✅ | ✅ | ✅ | ❌ | ✅ | ✅ | da rivedere (manca PT) |
| cipolla | ✅ | ✅ | ❌ | ❌ | ✅ | ❌ | da rivedere |

- Su 5 schede madri, 3 hanno passato tutti i controlli. Nessuna parola ha passato tutte e 6 le lingue: per ora nessun enigma è «🌍 Internazionale».
- Vulcano è quasi pronto: manca solo il portoghese, scartato per una differenza minima («lava» contro «lava, cenere e gas»).
- La difficoltà ora si calcola dai dati, cioè da quando il giocatore finto indovina: le 3 madri sono uscite «normale», non «facile» come nella prova del 5 dicembre.
- Niente caratteri cinesi né parole straniere in nessuna versione.

## Le 3 schede madri da approvare

Il tipo è indicato solo quando non è un fatto.

**Canguro** (normale)
1. È un animale notturno attivo soprattutto all'alba e al tramonto.
2. Si muove a balzi con le zampe posteriori robuste e la coda come appoggio.
3. Ha una coda spessa che usa come terzo appoggio quando si muove.
4. È un marsupiale originario dell'Australia, dove porta i piccoli nella tasca.
5. Questo animale tipico dell'Australia è il più grande tra i marsupiali.

⚠️ Secondo me da correggere a mano: l'1 si contraddice («notturno» ma «attivo all'alba e al tramonto»), e il 2 e il 3 ripetono entrambi la coda come appoggio. La revisora non se n'è accorta.

**Vulcano** (normale)
1. Si trova in molte parti del mondo, anche sott'acqua.
2. Può dormire per secoli e poi svegliarsi all'improvviso. _(immagine)_
3. Spara fuoco e cenere dal fianco di una montagna.
4. L'isola di Santorini deve la sua forma attuale a una grande eruzione di questo.
5. È una montagna che butta fuori lava dagli interni della Terra.

⚠️ Il 4 suona poco naturale («di questo»). Il 5 andrebbe meglio come «dall'interno della Terra».

**Cipolla** (normale)
1. Si trova in quasi tutte le cucine del mondo.
2. Si usa per dare sapore a molti piatti.
3. Si può mangiare cruda o cotta, intera o affettata.
4. Piena di strati, fa piangere chi la taglia. _(immagine)_
5. Bulbo commestibile, base di molte zuppe e sughi.

⚠️ «Cruda, cotta, piena» sono al femminile e quindi tradiscono il genere. La revisora non l'ha segnalato.

## Le versioni nelle altre lingue (solo quelle approvate dai controlli)

**Vulcano**
- EN: Found in many parts of the world, even underwater. / Can sleep for centuries and then wake up all of a sudden. / Fires fire and ash from the side of a mountain. / The island of Santorini owes its current shape to a great eruption of one. / A mountain that spews lava from deep inside the Earth. ⚠️ «Fires fire» è un errore che i controlli non hanno visto.
- ES: Se encuentra en muchas partes del mundo, también bajo el agua. / Puede dormir durante siglos y luego despertar de repente. / Escupe fuego y ceniza desde la ladera de una montaña. / La isla de Santorini debe su forma actual a una gran erupción de esto. / Es una montaña que expulsa lava desde las entrañas de la Tierra.
- FR: On en trouve dans de nombreuses régions du monde, même sous l'eau. / Peut dormir pendant des siècles puis se réveiller soudainement. / Crache du feu et des cendres par le flanc d'une montagne. / L'île de Santorin doit sa forme actuelle à une grande éruption de celui-ci. / C'est une montagne qui rejette de la lave des entrailles de la Terre.
- DE: Zu finden in vielen Teilen der Welt, auch unter dem Meeresspiegel. / Kann Jahrhunderte schlafen und dann plötzlich aufwachen. / Spuckt Feuer und Asche aus dem Hang eines Berges. / Man verdankt die heutige Form der Insel Santorini einem großen Ausbruch davon. / Eine Oeffnung in der Erde, durch die Lava aus dem Inneren austreten kann. ⚠️ «Oeffnung» va scritto «Öffnung».

**Canguro**
- PT: É um animal noturno, ativo sobretudo ao amanhecer e ao crepúsculo. / Move-se a saltos com as patas traseiras robustas e a cauda como apoio. / Tem uma cauda grossa que usa como terceiro apoio quando se move. / É um marsupial originário da Austrália, onde carrega os filhotes na bolsa. / Este animal típico da Austrália é o maior entre os marsupiais.
- FR: C'est un animal nocturne, actif surtout à l'aube et au crépuscule. / Se déplace par bonds grâce à ses puissantes pattes arrière et sa queue de soutien. / Possède une queue épaisse utilisée comme troisième point d'appui lors de ses déplacements. / Marsupial originaire d'Australie, qui porte ses petits dans une poche. / Cet animal emblématique d'Australie est le plus grand parmi les marsupiaux.

**Cipolla**
- EN: Found in almost every kitchen around the world. / Used to add flavor to many dishes. / Found raw or cooked, whole or sliced, in many dishes. / Found in layers, it makes you cry when cut. / Found in layers, it is the base of many soups and sauces. ⚠️ Quattro indizi iniziano con «Found», e il 4 e il 5 ripetono «in layers».
- FR: On le trouve dans presque toutes les cuisines du monde. / Sert à donner du goût à de nombreux plats. / Se mange crue ou cuite, entière ou tranchée. / Pleine de couches, elle fait pleurer qui la tranche. / Bulbe comestible, base de nombreuses soupes et sauces. ⚠️ «Oignon» è maschile, ma gli indizi 3 e 4 sono al femminile («crue, cuite, pleine, elle»): è un errore di grammatica copiato dall'italiano.

## Cosa è stato scartato e perché

- **Ombrello** (madre): in 4 prove Mira ha sempre messo pioggia o cielo nei primi due indizi, e il giocatore finto lo indovina subito.
- **Termometro** (madre): il 2° indizio parlava sempre di misurare la temperatura e svelava la risposta. Nelle prove precedenti era passato in italiano e inglese: il risultato cambia molto da una prova all'altra.
- **Canguro EN/ES/DE**: in inglese il 2° indizio (balzi + coda) basta per indovinare. Se Mira lo rende più vago solo in quella lingua, non corrisponde più alla madre. In tedesco è comparsa la parola inglese «using».
- **Vulcano PT**: il 5° indizio aggiungeva «cenere e gas»: è una differenza piccola, il confronto è troppo severo.
- **Cipolla ES/PT/DE**: il controllo del genere ha bocciato indizi normali (in spagnolo «cebolla» è femminile, come in italiano). In spagnolo il 4° indizio non bastava al giocatore finto.

## Cosa ho imparato e cosa propongo

1. **Il problema di scala va corretto nella madre, non nella lingua.** Se una traduzione è troppo facile, correggere solo quella lingua la rende diversa dalla madre. Propongo che il giocatore finto provi la madre in italiano E in inglese prima di approvarla. Così i primi due indizi diventano robusti per tutte le lingue.
2. **Serve un controllo di qualità per madrelingua.** I controlli attuali hanno lasciato passare «Fires fire», «Oeffnung», un indizio che si contraddice e aggettivi al femminile in italiano. Propongo una revisora per ogni lingua che legga solo grammatica e naturalezza, con il ragionamento acceso.
3. **Il confronto con la madre è troppo severo sui dettagli** («lava» contro «lava, cenere e gas», «ascella» contro «braccio»). Propongo di bocciare solo quando l'indizio rende la parola più facile o più difficile da trovare.
4. **Il controllo del genere sbaglia nelle lingue con il femminile.** Propongo di segnalare il genere solo quando in quella lingua la soluzione ha un genere diverso da quello delle risposte alternative più probabili.
5. **Alcune parole sono quasi impossibili da rendere vaghe** (ombrello). Propongo di scartarle subito dopo 2 madri fallite e passare a parole dell'elenco `parole_nuove.json` dell'altro thread.
6. **Mira è più lenta quando lavora per il Detective.** Le 5 parole hanno richiesto circa 25 minuti a Mira libera. Una parola richiede da 2 a 9 minuti.

Le schede madri vanno approvate da te prima di produrne altre. Dimmi se le 3 qui sopra vanno bene (con le correzioni segnate) e quali proposte applicare.
