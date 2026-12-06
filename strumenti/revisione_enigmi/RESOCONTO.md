# Allusive: revisione degli enigmi

## Catalogo completo (aggiornato la sera del 6 dicembre 2026)

- Rivisti **tutti i 390 enigmi** del catalogo: i 20 del campione qui sotto più 370 nei file `lotti/c001.json` … `lotti/c074.json`.
- **6 approvati** così come erano, **384 corretti**, **0 scartati**.
- Ogni enigma ha le **6 lingue** (italiano come scheda madre, inglese, spagnolo, portoghese del Brasile, francese, tedesco), con gli stessi indizi nello stesso ordine.
- Ogni lingua ha anche **5 spiegazioni brevi**, una per indizio, da mostrare a fine partita.
- Ogni enigma ha la **portata**:
  - «internazionale» per 385 enigmi;
  - «it» (solo italiano) per 5 enigmi: larice, estuario, appennini, po, tevere. Sono parole poco note all'estero o troppo tecniche. Meglio non usarle in 1v1, tornei e Daily internazionali.
  - Estuario è confermato da Andrei; per gli altri 4 la scelta va ancora confermata.
- **Difficoltà corretta in 210 enigmi.** Prima quasi tutto era «media» (344 su 390). Ora sono:
  - 205 facili;
  - 164 medi;
  - 14 difficili;
  - 5 esperti;
  - 2 leggendari.
  È una stima: quando gli enigmi saranno nel gioco va controllata con i dati dei giocatori (`confronta_difficolta.py`).
- Correzioni più frequenti:
  - aggettivi e participi che tradivano il genere della risposta;
  - quinto indizio uguale a una definizione da dizionario;
  - luoghi negli indizi iniziali (ora solo negli ultimi due);
  - numeri e date;
  - nomi di persona;
  - parole con la stessa radice della risposta, anche tradotte (per esempio Moscova per Mosca, Brasilia per Brasile, «ice» per Iceland);
  - primi indizi troppo rivelatori.
- Tutti i file superano:
  - `controlla.py`: 0 problemi;
  - `prova_vettori.py`: nessun enigma «troppo facile», cioè con la soluzione tra le 10 parole più vicine dopo 2 indizi.
- Il file del gioco `apps/gioco/assets/dati/enigmi.json` **non è stato toccato**. Per usare la revisione bisogna:
  1. unire i lotti in un nuovo file;
  2. aggiornare il formato che legge l'app (lingue, spiegazioni, portata);
  3. fare una nuova build.
- Ancora da fare: gli enigmi in attesa nel pannello admin. Si fanno appena arriva il file dal pulsante «Esporta».

---

# Campione di prova (i primi 20 enigmi)

Data: 6 dicembre 2026. Lavoro fatto da Claude, senza usare Mira e senza toccare il gioco pubblicato.

## In breve

- Ho rivisto **20 enigmi** scelti a caso dal catalogo di 390, con tutte le difficoltà (12 media, 3 difficile, 3 facile, 1 esperto, 1 leggendario).
- **1 approvato** così com'è (nebbia), **19 corretti**, **0 scartati**. Pechino all'inizio era scartato, poi l'ho recuperato quando mi hai detto che i nomi di luogo vanno bene.
- Per ognuno ci sono le **6 lingue**: italiano (scheda madre), inglese, spagnolo, portoghese, francese e tedesco, con le stesse informazioni nello stesso ordine.
- Tutte le versioni superano i controlli automatici: al massimo 18 parole, nessun numero, nessuna parola nascosta né radice o traduzione, solo lettere della lingua.
- **Difficoltà**: 9 enigmi su 20 avevano la difficoltà sbagliata. Bilancia, idrogeno e ferro erano segnati «difficile» ma sono facili o medi. Canguro, miele, oceano e lavagna sono facili, non medi. Equilibrio è difficile, e calzolaio non è facile ma medio. Queste difficoltà sono una mia stima: quando gli enigmi saranno nel gioco si possono controllare con le statistiche dei giocatori.

## Regole che ho seguito

- Scala degli indizi: il primo va bene per almeno 20 risposte, il secondo per almeno 10, il terzo per 3-5, il quarto per al massimo 2, il quinto per una sola.
- Mai la parola, le sue forme, la sua radice o la sua traduzione. Al massimo 18 parole per indizio. Niente numeri, date, persone o marche.
- **Nomi di luogo** (Australia, Cina, Polo Sud): ammessi, come hai detto tu, ma solo negli ultimi indizi, perché all'inizio la svelano.
- **Simboli e formule chimiche** (H, H2O): ammessi, come hai detto tu, ma solo negli indizi 4 e 5, e mai quando sono l'inizio della parola stessa («Fe» per ferro).
- Il genere grammaticale non deve tradire la risposta: uso frasi come «Si usa...», «Cela sert à...», «Man findet so etwas...».

## Problemi che si ripetono in tutto il catalogo

Ho fatto anche un controllo automatico rapido su tutti i 390 enigmi. I numeri sono stime da verificare a mano:

- circa **50** contengono numeri (cifre o numeri scritti in lettere);
- circa **75** hanno il primo o il secondo indizio di 3 parole o meno, quindi troppo vago o troppo secco;
- circa **45** parlano in prima persona («Sono...», «Posso...»), e spesso il genere tradisce la risposta;
- circa **25** contengono una parola della stessa famiglia della risposta (riso/risotto, caffè/caffeina, ghiacciaio/ghiaccio);
- circa **12** hanno un indizio quasi uguale alla definizione finale;
- caratteri cinesi: **nessuno** nel catalogo attuale;
- difficoltà: quasi tutti sono segnati «media» (344 su 390), non «facile». Nel campione, però, quasi una difficoltà su 2 era sbagliata.

## Una cosa da decidere

**Portoghese**: ho scritto in portoghese del Brasile (per esempio «esporte», «foguete», «úmido»). Se preferisci il portoghese del Portogallo, si cambiano poche parole, e alcune risposte accettate sono già in entrambe le forme («foguete/foguetão», «hidrogênio/hidrogénio»).

## Gli enigmi uno per uno

### 1. deserto: ✏️ Corretto

Difficoltà: media · è nel Daily

**Perché:** L'indizio 1 usava un aggettivo maschile («molto freddo») che tradisce il genere; l'indizio 4 ripeteva quasi la definizione. Scala di rivelazione rifatta dal generico al preciso.

<details><summary>Prima (italiano)</summary>

1. Posso essere anche molto freddo.
2. La vegetazione è generalmente scarsa.
3. In alcune mie zone si formano dune.
4. Le precipitazioni sono rarissime.
5. Sono un ambiente estremamente arido.

</details>

**Italiano (scheda madre)**: risposte accettate: deserto, deserti

1. È un ambiente naturale che si può attraversare a piedi.
2. Ci vivono piante e animali capaci di resistere a condizioni difficili.
3. Piove raramente e la vegetazione è molto scarsa.
4. Il vento vi accumula la sabbia formando dune.
5. È una vasta regione molto arida, dove l'acqua scarseggia tutto l'anno.

**Inglese**: risposte accettate: desert, deserts

1. It is a natural environment that can be crossed on foot.
2. Plants and animals living there can withstand harsh conditions.
3. It rarely rains there and vegetation is very sparse.
4. The wind piles up sand there, forming dunes.
5. It is a vast, very dry region where water is scarce all year round.

**Spagnolo**: risposte accettate: desierto, desiertos

1. Es un ambiente natural que se puede atravesar a pie.
2. Allí viven plantas y animales capaces de resistir condiciones difíciles.
3. Llueve muy poco y la vegetación es muy escasa.
4. El viento acumula allí la arena y forma dunas.
5. Es una región extensa y muy árida, donde el agua escasea todo el año.

**Portoghese (Brasile)**: risposte accettate: deserto, desertos

1. É um ambiente natural que se pode atravessar a pé.
2. Ali vivem plantas e animais capazes de resistir a condições difíceis.
3. Chove raramente e a vegetação é muito escassa.
4. O vento acumula ali a areia, formando dunas.
5. É uma região vasta e muito árida, onde a água é escassa o ano todo.

**Francese**: risposte accettate: désert, déserts

1. C'est un milieu naturel que l'on peut traverser à pied.
2. Les plantes et les animaux qui y vivent supportent des conditions difficiles.
3. Il y pleut rarement et la végétation y est très clairsemée.
4. Le vent y accumule le sable en formant des dunes.
5. C'est une vaste région très aride, où l'eau manque toute l'année.

**Tedesco**: risposte accettate: Wüste, Wüsten

1. Es ist ein natürlicher Lebensraum, den man zu Fuß durchqueren kann.
2. Pflanzen und Tiere, die dort leben, halten harte Bedingungen aus.
3. Es regnet dort selten, und es wächst nur wenig.
4. Der Wind häuft dort Sand zu Dünen auf.
5. Eine weite, sehr trockene Gegend, in der das ganze Jahr Wasser fehlt.

### 2. ciclismo: ✏️ Corretto

Difficoltà: media · è nel Daily

**Perché:** L'indizio 1 («gare a tappe») faceva capire subito la risposta; l'indizio 5 conteneva «bicicletta», della stessa radice della parola nascosta. Indizi 2 e 3 troppo corti e vaghi.

<details><summary>Prima (italiano)</summary>

1. Prevede gare a tappe.
2. Può essere su pista.
3. Richiede resistenza.
4. Si pratica pedalando su due ruote.
5. Sport che comprende competizioni e attività praticate in bicicletta.

</details>

**Italiano (scheda madre)**: risposte accettate: ciclismo

1. Si pratica sia per divertimento sia in competizioni ufficiali.
2. Allena soprattutto le gambe e la resistenza.
3. Le gare possono svolgersi su strada, su pista o su sterrato.
4. Si indossa il casco e si spinge sui pedali.
5. È lo sport praticato su un veicolo a pedali, da soli o in squadra.

**Inglese**: risposte accettate: cycling, biking, bike riding

1. It is done both for fun and in official competitions.
2. It mainly trains the legs and endurance.
3. Races can take place on roads, on tracks or on dirt trails.
4. You wear a helmet and push on the pedals.
5. It is the sport practised on a pedal-powered vehicle, alone or in teams.

**Spagnolo**: risposte accettate: ciclismo

1. Se practica tanto por diversión como en competiciones oficiales.
2. Entrena sobre todo las piernas y la resistencia.
3. Las carreras pueden ser en carretera, en pista o en tierra.
4. Se lleva casco y se empuja con los pies sobre los pedales.
5. Es el deporte que se practica sobre un vehículo de pedales, solo o en equipo.

**Portoghese (Brasile)**: risposte accettate: ciclismo

1. Pratica-se tanto por diversão como em competições oficiais.
2. Treina sobretudo as pernas e a resistência.
3. As corridas podem ser na estrada, na pista ou em terra batida.
4. Usa-se capacete e empurram-se os pedais com os pés.
5. É o esporte praticado em um veículo a pedal, sozinho ou em equipe.

**Francese**: risposte accettate: cyclisme, vélo

1. On peut s'y adonner pour le plaisir ou en compétition officielle.
2. Cela fait surtout travailler les jambes et l'endurance.
3. Les courses ont lieu sur route, sur piste ou sur des chemins de terre.
4. On porte un casque et on appuie sur des pédales.
5. C'est le sport pratiqué sur un véhicule à pédales, seul ou en équipe.

**Tedesco**: risposte accettate: Radsport, Radfahren

1. Man betreibt es zum Vergnügen oder in offiziellen Wettkämpfen.
2. Es trainiert vor allem die Beine und die Ausdauer.
3. Rennen finden auf Straßen, auf Bahnen oder auf Schotterwegen statt.
4. Man trägt einen Helm und tritt in die Pedale.
5. Die Sportart, die man auf einem Fahrzeug mit Pedalen betreibt, allein oder im Team.

### 3. canguro: ✏️ Corretto

Difficoltà: media → **facile**

**Perché:** Gli indizi 1 e 2 erano lunghi e già molto specifici, e l'Australia compariva al terzo indizio, troppo presto. Riordinati dal generico al preciso; l'Australia resta solo nell'ultimo indizio.

<details><summary>Prima (italiano)</summary>

1. Il suo modo di spostarsi è legato alla particolare struttura delle zampe.
2. Utilizza una coda robusta per sostenersi e mantenere stabilità.
3. È originario dell'Australia e delle regioni vicine.
4. I piccoli completano parte dello sviluppo in una tasca materna.
5. È un marsupiale noto per i lunghi salti sulle zampe posteriori.

</details>

**Italiano (scheda madre)**: risposte accettate: canguro, canguri

1. È un animale che vive allo stato selvatico in ampie pianure.
2. Si sposta saltando grazie a zampe posteriori molto forti.
3. Usa una coda robusta per restare in equilibrio.
4. I piccoli crescono per mesi in una tasca sulla pancia della madre.
5. È il grande marsupiale saltatore simbolo dell'Australia.

**Inglese**: risposte accettate: kangaroo, kangaroos

1. It is an animal that lives in the wild on wide plains.
2. It moves by hopping on very strong hind legs.
3. It uses a sturdy tail to keep its balance.
4. The young grow for months in a pouch on the mother's belly.
5. It is the large hopping marsupial that is the symbol of Australia.

**Spagnolo**: risposte accettate: canguro, canguros

1. Es un animal que vive en libertad en grandes llanuras.
2. Se desplaza a saltos gracias a unas patas traseras muy fuertes.
3. Usa una cola robusta para mantener el equilibrio.
4. Las crías crecen durante meses en una bolsa en el vientre de la madre.
5. Es el gran marsupial saltador, símbolo de Australia.

**Portoghese (Brasile)**: risposte accettate: canguru, cangurus

1. É um animal que vive em liberdade em grandes planícies.
2. Anda aos saltos graças a patas traseiras muito fortes.
3. Usa uma cauda robusta para manter o equilíbrio.
4. Os filhotes crescem durante meses numa bolsa na barriga da mãe.
5. É o grande marsupial saltador, símbolo da Austrália.

**Francese**: risposte accettate: kangourou, kangourous

1. C'est un animal qui vit à l'état sauvage dans de vastes plaines.
2. Cet animal se déplace en bondissant grâce à des pattes arrière très puissantes.
3. Une queue robuste lui sert à garder l'équilibre.
4. Les petits grandissent pendant des mois dans une poche sur le ventre de leur mère.
5. C'est le grand marsupial sauteur, symbole de l'Australie.

**Tedesco**: risposte accettate: Känguru, Kängurus

1. Ein Tier, das in freier Wildbahn auf weiten Ebenen lebt.
2. Es bewegt sich mit sehr kräftigen Hinterbeinen springend fort.
3. Ein kräftiger Schwanz hilft ihm, das Gleichgewicht zu halten.
4. Die Jungen wachsen monatelang in einem Beutel am Bauch der Mutter heran.
5. Das große hüpfende Beuteltier, das als Symbol Australiens gilt.

### 4. antartide: ✏️ Corretto

Difficoltà: media

**Perché:** Errore di grammatica («è coperto»: Antartide è femminile). Il Polo Sud al quarto indizio e i pinguini al terzo restringevano troppo presto: riordinati, il Polo Sud resta solo nell'ultimo indizio.

<details><summary>Prima (italiano)</summary>

1. Per gran parte dell'anno è coperto dal buio o dalla luce continua.
2. Non ha una popolazione stabile.
3. Qui vivono pinguini e foche.
4. Si trova intorno al Polo Sud.
5. È il continente più freddo e ricoperto di ghiaccio.

</details>

**Italiano (scheda madre)**: risposte accettate: antartide, antartico

1. È una parte del mondo che molti conoscono solo dalle fotografie.
2. Qui alcuni mesi sono di buio quasi continuo, altri di luce senza tramonto.
3. Non ha abitanti stabili, ma ospita basi di ricercatori.
4. Sulle sue coste vivono pinguini e foche.
5. È il continente ghiacciato che circonda il Polo Sud.

**Inglese**: risposte accettate: antarctica, antarctic

1. It is a part of the world that many people know only from photographs.
2. Here some months are almost always dark, others bright with no sunset.
3. It has no permanent inhabitants, but it hosts research bases.
4. Penguins and seals live along its coasts.
5. It is the frozen continent surrounding the South Pole.

**Spagnolo**: risposte accettate: antártida, antártica

1. Es una parte del mundo que muchos solo conocen por fotografías.
2. Aquí hay meses de oscuridad casi continua y otros de luz sin ocaso.
3. No tiene habitantes permanentes, pero alberga bases de investigación.
4. En sus costas viven pingüinos y focas.
5. Es el continente helado que rodea el Polo Sur.

**Portoghese (Brasile)**: risposte accettate: antártida, antártica

1. É uma parte do mundo que muitos só conhecem por fotografias.
2. Aqui há meses de escuridão quase contínua e outros de luz sem pôr do sol.
3. Não tem habitantes permanentes, mas abriga bases de pesquisa.
4. Nas suas costas vivem pinguins e focas.
5. É o continente gelado que rodeia o Polo Sul.

**Francese**: risposte accettate: antarctique, antarctide

1. C'est une partie du monde que beaucoup ne connaissent qu'en photo.
2. Ici, certains mois sont presque toujours sombres, d'autres sans coucher de soleil.
3. Aucun habitant permanent n'y vit, mais on y trouve des bases scientifiques.
4. Des manchots et des phoques vivent sur ses côtes.
5. C'est le continent glacé qui entoure le pôle Sud.

**Tedesco**: risposte accettate: Antarktis

1. Ein Teil der Welt, den viele nur von Fotos kennen.
2. Hier sind manche Monate fast durchgehend dunkel, andere ohne Sonnenuntergang.
3. Es gibt keine dauerhaften Bewohner, aber Forschungsstationen.
4. An den Küsten leben Pinguine und Robben.
5. Der vereiste Kontinent rund um den Südpol.

### 5. fisioterapista: ✏️ Corretto

Difficoltà: media

**Perché:** Enigma buono, ritocchi leggeri: l'indizio 2 era poco chiaro («Può lavorare dopo un infortunio»), l'indizio 5 usava «riabilitazione» già presente nel 3 e un maschile («il professionista») che non vale per tutte le forme.

<details><summary>Prima (italiano)</summary>

1. Opera nel campo della salute.
2. Può lavorare dopo un infortunio.
3. Utilizza esercizi e tecniche riabilitative.
4. Aiuta a recuperare movimento e funzionalità.
5. Professionista della riabilitazione motoria.

</details>

**Italiano (scheda madre)**: risposte accettate: fisioterapista, fisioterapisti, fisioterapiste

1. Lavora nel campo della salute.
2. Interviene spesso dopo un infortunio o un intervento chirurgico.
3. Utilizza esercizi e tecniche di riabilitazione.
4. Aiuta i pazienti a recuperare il movimento di muscoli e articolazioni.
5. Figura sanitaria che rimette in movimento il corpo con esercizi e massaggi.

**Inglese**: risposte accettate: physiotherapist, physical therapist, physio

1. This person works in the field of health.
2. They often step in after an injury or surgery.
3. They use rehabilitation exercises and techniques.
4. They help patients recover the movement of muscles and joints.
5. A health professional who gets the body moving again with exercises and massage.

**Spagnolo**: risposte accettate: fisioterapeuta, fisioterapeutas, kinesiólogo, kinesióloga

1. Trabaja en el ámbito de la salud.
2. Suele intervenir después de una lesión o una operación.
3. Utiliza ejercicios y técnicas de rehabilitación.
4. Ayuda a los pacientes a recuperar el movimiento de músculos y articulaciones.
5. Profesional de la salud que devuelve el movimiento al cuerpo con ejercicios y masajes.

**Portoghese (Brasile)**: risposte accettate: fisioterapeuta, fisioterapeutas

1. Trabalha na área da saúde.
2. Costuma atuar depois de uma lesão ou de uma cirurgia.
3. Usa exercícios e técnicas de reabilitação.
4. Ajuda os pacientes a recuperar o movimento dos músculos e das articulações.
5. Profissional de saúde que devolve o movimento ao corpo com exercícios e massagens.

**Francese**: risposte accettate: kinésithérapeute, kiné, physiothérapeute

1. Cette personne travaille dans le domaine de la santé.
2. On fait souvent appel à ce métier après une blessure ou une opération.
3. Ce métier utilise des exercices et des techniques de rééducation.
4. Le but est d'aider les patients à retrouver le mouvement des muscles et des articulations.
5. Métier de la santé qui remet le corps en mouvement grâce à des exercices et des massages.

**Tedesco**: risposte accettate: Physiotherapeut, Physiotherapeutin, Krankengymnast, Krankengymnastin

1. Diese Person arbeitet im Gesundheitswesen.
2. Man braucht sie oft nach einer Verletzung oder Operation.
3. Dabei kommen Übungen und Techniken der Rehabilitation zum Einsatz.
4. Ziel ist, dass Patienten Muskeln und Gelenke wieder gut bewegen können.
5. Gesundheitsberuf, der den Körper mit Übungen und Massagen wieder in Bewegung bringt.

### 6. nebbia: ✅ Approvato

Difficoltà: media · è nel Daily

**Perché:** Rispetta già le regole: scala dal vago al preciso, frasi brevi, nessun genere che tradisce, nessun numero. Testo italiano lasciato com'è.

**Italiano (scheda madre)**: risposte accettate: nebbia, nebbie, foschia

1. È comune con aria umida.
2. Può dissolversi al sole.
3. Rende difficile guidare.
4. È simile a una nube a livello del suolo.
5. Sospensione di minuscole goccioline d'acqua vicino al terreno che riduce la visibilità.

**Inglese**: risposte accettate: fog, mist, haze

1. It is common when the air is humid.
2. It can clear away in the sun.
3. It makes driving difficult.
4. It is like a cloud at ground level.
5. Tiny water droplets hanging near the ground that reduce visibility.

**Spagnolo**: risposte accettate: niebla, neblina, bruma

1. Es frecuente cuando el aire es húmedo.
2. Puede disiparse con el sol.
3. Dificulta la conducción.
4. Se parece a una nube a ras de suelo.
5. Gotitas de agua diminutas suspendidas cerca del suelo que reducen la visibilidad.

**Portoghese (Brasile)**: risposte accettate: nevoeiro, neblina, névoa, bruma, cerração

1. É comum quando o ar está úmido.
2. Pode se dissipar com o sol.
3. Dificulta dirigir.
4. Parece uma nuvem rente ao chão.
5. Gotículas de água minúsculas suspensas perto do chão que reduzem a visibilidade.

**Francese**: risposte accettate: brouillard, brume

1. C'est fréquent quand l'air est humide.
2. Cela peut se dissiper au soleil.
3. Cela rend la conduite difficile.
4. On dirait un nuage au ras du sol.
5. Fines gouttelettes d'eau en suspension près du sol qui réduisent la visibilité.

**Tedesco**: risposte accettate: Nebel, Dunst

1. Es tritt häufig bei feuchter Luft auf.
2. In der Sonne kann es sich auflösen.
3. Es erschwert das Autofahren.
4. Es sieht aus wie eine Wolke direkt über dem Boden.
5. Winzige Wassertröpfchen in Bodennähe, die die Sicht verringern.

### 7. razzo: ✏️ Corretto

Difficoltà: media

**Perché:** Il primo indizio («spinta prodotta da gas espulsi») era già quasi la soluzione: spoiler all'inizio. Scala riordinata dal vago al preciso.

<details><summary>Prima (italiano)</summary>

1. Il suo funzionamento si basa sulla spinta prodotta da gas espulsi.
2. Può raggiungere altezze molto elevate.
3. È in grado di operare anche dove non c'è aria.
4. Viene utilizzato per portare satelliti e sonde in orbita.
5. È il veicolo spaziale che si solleva grazie alla spinta dei motori.

</details>

**Italiano (scheda madre)**: risposte accettate: razzo, razzi

1. È un mezzo che può portare carichi molto lontano.
2. Può raggiungere altezze molto elevate.
3. Funziona anche dove non c'è aria.
4. Si solleva spingendo verso il basso getti di gas caldissimi.
5. Serve a lanciare satelliti e sonde nello spazio.

**Inglese**: risposte accettate: rocket, rockets

1. It can carry loads a very long way.
2. It can reach very great heights.
3. It works even where there is no air.
4. It lifts off by blasting jets of very hot gas downwards.
5. It is used to launch satellites and probes into space.

**Spagnolo**: risposte accettate: cohete, cohetes

1. Puede transportar cargas muy lejos.
2. Puede alcanzar alturas muy elevadas.
3. Funciona incluso donde no hay aire.
4. Despega expulsando hacia abajo chorros de gas muy caliente.
5. Sirve para lanzar satélites y sondas al espacio.

**Portoghese (Brasile)**: risposte accettate: foguete, foguetes, foguetão

1. Pode transportar cargas para muito longe.
2. Pode atingir alturas muito elevadas.
3. Funciona até onde não há ar.
4. Decola lançando para baixo jatos de gás muito quente.
5. Serve para lançar satélites e sondas no espaço.

**Francese**: risposte accettate: fusée, fusées

1. Cela peut transporter des charges très loin.
2. Cela peut atteindre de très hautes altitudes.
3. Cela fonctionne même là où il n'y a pas d'air.
4. Le décollage se fait en projetant vers le bas des jets de gaz brûlants.
5. Cela sert à lancer des satellites et des sondes dans l'espace.

**Tedesco**: risposte accettate: Rakete, Raketen

1. Damit lassen sich Lasten sehr weit befördern.
2. Damit erreicht man sehr große Höhen.
3. Der Antrieb funktioniert sogar dort, wo es keine Luft gibt.
4. Beim Start werden heiße Gasstrahlen nach unten ausgestoßen.
5. Damit bringt man Satelliten und Sonden ins All.

### 8. miele: ✏️ Corretto

Difficoltà: media → **facile** · è nel Daily

**Perché:** L'indizio 3 («Il colore dipende dall'origine») non restringeva quasi nulla; l'indizio 1 era troppo specifico per stare all'inizio. Ultimo indizio senza «lo» maschile.

<details><summary>Prima (italiano)</summary>

1. Può cristallizzare.
2. Si usa per dolcificare.
3. Il colore dipende dall'origine.
4. È conservato dalle api nei favi.
5. Sostanza dolce prodotta dalle api a partire da nettare o melata.

</details>

**Italiano (scheda madre)**: risposte accettate: miele, mieli

1. Si trova facilmente in quasi ogni cucina.
2. Si usa per addolcire bevande e dolci.
3. Ha una consistenza densa e appiccicosa e un colore dorato.
4. Col tempo può cristallizzare nel barattolo.
5. Sostanza che le api producono dal nettare dei fiori.

**Inglese**: risposte accettate: honey

1. It is easy to find in almost any kitchen.
2. It is used to sweeten drinks and desserts.
3. It is thick, sticky and golden in colour.
4. Over time it can crystallise in the jar.
5. A substance bees make from the nectar of flowers.

**Spagnolo**: risposte accettate: miel, mieles

1. Se encuentra fácilmente en casi cualquier cocina.
2. Se usa para endulzar bebidas y postres.
3. Tiene una textura densa y pegajosa y un color dorado.
4. Con el tiempo puede cristalizar en el tarro.
5. Sustancia que las abejas elaboran a partir del néctar de las flores.

**Portoghese (Brasile)**: risposte accettate: mel, méis

1. É fácil de encontrar em quase toda cozinha.
2. Serve para adoçar bebidas e sobremesas.
3. Tem textura densa e pegajosa e cor dourada.
4. Com o tempo pode cristalizar no pote.
5. Substância que as abelhas produzem a partir do néctar das flores.

**Francese**: risposte accettate: miel, miels

1. On en trouve facilement dans presque toutes les cuisines.
2. Cela sert à sucrer les boissons et les desserts.
3. Sa texture est épaisse et collante, sa couleur dorée.
4. Avec le temps, cela peut cristalliser dans le pot.
5. Substance que les abeilles fabriquent à partir du nectar des fleurs.

**Tedesco**: risposte accettate: Honig

1. Man findet es in fast jeder Küche.
2. Damit süßt man Getränke und Desserts.
3. Die Masse ist dickflüssig, klebrig und goldgelb.
4. Mit der Zeit kann der Inhalt im Glas kristallisieren.
5. Ein Stoff, den Bienen aus dem Nektar von Blüten herstellen.

### 9. equilibrio: ✏️ Corretto

Difficoltà: media → **difficile**

**Perché:** Indizi lunghi e fumosi (il 2 superava di fatto la soglia di chiarezza), il 3 e il 4 dicevano quasi la stessa cosa. Riscritti brevi con una scala vera.

<details><summary>Prima (italiano)</summary>

1. Può essere raggiunto, mantenuto oppure perso nel corso del tempo.
2. Dipende spesso dalla relazione tra elementi che non devono prevalere l'uno sull'altro.
3. È importante nella vita quotidiana e nel benessere fisico e mentale.
4. La sua mancanza può provocare instabilità o disordine.
5. È fondamentale per mantenere una posizione senza cadere.

</details>

**Italiano (scheda madre)**: risposte accettate: equilibrio, equilibri

1. Si può raggiungere, mantenere oppure perdere.
2. Conta sia per il corpo sia per la mente.
3. Si cerca tra lavoro e vita privata, tra dare e ricevere.
4. Si allena camminando su una trave stretta senza appoggi.
5. Stato in cui forze opposte si compensano e nulla pende da una parte.

**Inglese**: risposte accettate: balance, equilibrium

1. It can be reached, kept or lost.
2. It matters for both the body and the mind.
3. People seek it between work and private life, between giving and taking.
4. It is trained by walking along a narrow beam without support.
5. A state in which opposing forces cancel out and nothing tips to one side.

**Spagnolo**: risposte accettate: equilibrio

1. Se puede alcanzar, mantener o perder.
2. Importa tanto para el cuerpo como para la mente.
3. Se busca entre el trabajo y la vida privada, entre dar y recibir.
4. Se entrena caminando sobre una viga estrecha sin apoyos.
5. Estado en el que fuerzas opuestas se compensan y nada se inclina hacia un lado.

**Portoghese (Brasile)**: risposte accettate: equilíbrio

1. Pode-se alcançar, manter ou perder.
2. Importa tanto para o corpo quanto para a mente.
3. Busca-se entre o trabalho e a vida pessoal, entre dar e receber.
4. Treina-se andando sobre uma trave estreita sem apoio.
5. Estado em que forças opostas se compensam e nada pende para um lado.

**Francese**: risposte accettate: équilibre

1. Cela peut s'atteindre, se garder ou se perdre.
2. Cela compte pour le corps comme pour l'esprit.
3. On cherche cela entre travail et vie privée, entre donner et recevoir.
4. Cela s'entraîne en marchant sur une poutre étroite sans appui.
5. État où des forces opposées se compensent et où rien ne penche d'un côté.

**Tedesco**: risposte accettate: Gleichgewicht, Balance

1. Man kann es erreichen, halten oder verlieren.
2. Es ist wichtig für Körper und Geist.
3. Man sucht es zwischen Arbeit und Privatleben, zwischen Geben und Nehmen.
4. Man trainiert es, indem man ohne Halt über einen schmalen Balken geht.
5. Ein Zustand, in dem sich entgegengesetzte Kräfte aufheben und nichts zu einer Seite kippt.

### 10. pechino: ✏️ Corretto

Difficoltà: media

**Perché:** Prima l'avevo scartato per i nomi di luogo, ma Andrei ha confermato che i luoghi sono ammessi. Corretto: gli indizi 1 e 2 (piazza e palazzo, muraglia) erano già molto specifici e le Olimpiadi, che la identificano da sole, stavano al terzo posto. Ora i nomi (Cina) e le Olimpiadi stanno solo negli ultimi due indizi.

<details><summary>Prima (italiano)</summary>

1. Ospita un'enorme piazza e un antico palazzo imperiale.
2. Nella sua area si trovano alcuni tratti di una lunga muraglia.
3. Ha ospitato i Giochi olimpici sia estivi sia invernali.
4. Si trova nel nord-est del suo paese.
5. È la capitale della Cina.

</details>

**Italiano (scheda madre)**: risposte accettate: pechino, beijing

1. È una metropoli enorme, con un traffico intenso.
2. Ha inverni freddi e secchi ed estati calde.
3. È una capitale asiatica con un antico palazzo imperiale.
4. È l'unica città ad aver ospitato i Giochi olimpici estivi e invernali.
5. È la capitale della Cina.

**Inglese**: risposte accettate: beijing, peking

1. It is a huge metropolis with heavy traffic.
2. Its climate has cold, dry winters and hot summers.
3. It is an Asian capital with an ancient imperial palace.
4. It is the only city to have hosted both the Summer and Winter Olympics.
5. It is the capital of China.

**Spagnolo**: risposte accettate: pekín, beijing

1. Es una metrópoli enorme con mucho tráfico.
2. Tiene inviernos fríos y secos y veranos calurosos.
3. Es una capital asiática con un antiguo palacio imperial.
4. Es la única ciudad que ha acogido los Juegos Olímpicos de verano y de invierno.
5. Es la capital de China.

**Portoghese (Brasile)**: risposte accettate: pequim, beijing

1. É uma metrópole enorme, com trânsito intenso.
2. Tem invernos frios e secos e verões quentes.
3. É uma capital asiática com um antigo palácio imperial.
4. É a única cidade que sediou os Jogos Olímpicos de verão e de inverno.
5. É a capital da China.

**Francese**: risposte accettate: pékin, beijing

1. C'est une immense métropole à la circulation intense.
2. Les hivers y sont froids et secs, les étés chauds.
3. C'est une capitale asiatique dotée d'un ancien palais impérial.
4. C'est la seule ville à avoir accueilli les Jeux olympiques d'été et d'hiver.
5. C'est la capitale de la Chine.

**Tedesco**: risposte accettate: Peking, Beijing

1. Es ist eine riesige Metropole mit dichtem Verkehr.
2. Die Winter sind kalt und trocken, die Sommer heiß.
3. Es ist eine asiatische Hauptstadt mit einem alten Kaiserpalast.
4. Es ist die einzige Stadt, die Olympische Sommer- und Winterspiele ausgetragen hat.
5. Es ist die Hauptstadt Chinas.

### 11. oceano: ✏️ Corretto

Difficoltà: media → **facile** · è nel Daily

**Perché:** Gli indizi 4 e 5 dicevano la stessa cosa («distesa di acqua salata»), quindi il quarto svelava già la soluzione. Nuovo indizio 4 sulle profondità inesplorate.

<details><summary>Prima (italiano)</summary>

1. Ospita ecosistemi profondi.
2. Influenza il clima globale.
3. Ha correnti e maree.
4. È una grandissima distesa di acqua salata.
5. Vasta distesa di acqua salata che separa grandi masse continentali.

</details>

**Italiano (scheda madre)**: risposte accettate: oceano, oceani

1. Ospita una varietà enorme di forme di vita.
2. Influenza il clima di tutto il pianeta.
3. Ha correnti, maree e onde.
4. Le sue profondità restano in gran parte inesplorate.
5. È una distesa immensa di acqua salata che separa i continenti.

**Inglese**: risposte accettate: ocean, oceans

1. It is home to a huge variety of life forms.
2. It influences the climate of the whole planet.
3. It has currents, tides and waves.
4. Its depths remain largely unexplored.
5. An immense expanse of salt water that separates the continents.

**Spagnolo**: risposte accettate: océano, océanos

1. Alberga una enorme variedad de formas de vida.
2. Influye en el clima de todo el planeta.
3. Tiene corrientes, mareas y olas.
4. Sus profundidades siguen en gran parte inexploradas.
5. Inmensa extensión de agua salada que separa los continentes.

**Portoghese (Brasile)**: risposte accettate: oceano, oceanos

1. Abriga uma enorme variedade de formas de vida.
2. Influencia o clima de todo o planeta.
3. Tem correntes, marés e ondas.
4. Suas profundezas continuam em grande parte inexploradas.
5. Imensa extensão de água salgada que separa os continentes.

**Francese**: risposte accettate: océan, océans

1. On y trouve une immense variété de formes de vie.
2. Cela influence le climat de toute la planète.
3. On y observe des courants, des marées et des vagues.
4. Ses profondeurs restent en grande partie inexplorées.
5. Immense étendue d'eau salée qui sépare les continents.

**Tedesco**: risposte accettate: Ozean, Ozeane, Weltmeer

1. Dort lebt eine riesige Vielfalt an Lebewesen.
2. Das Klima des ganzen Planeten wird davon beeinflusst.
3. Es gibt dort Strömungen, Gezeiten und Wellen.
4. Die Tiefen sind großenteils noch unerforscht.
5. Eine riesige Salzwasserfläche, die die Kontinente voneinander trennt.

### 12. lavagna: ✏️ Corretto

Difficoltà: media → **facile**

**Perché:** L'indizio 3 («nera, verde oppure bianca») in inglese e francese diventa quasi la risposta (blackboard, whiteboard, tableau noir). Il primo indizio con la scuola restringeva troppo presto. Riordinato.

<details><summary>Prima (italiano)</summary>

1. È molto utilizzata nei contesti scolastici e formativi.
2. Su di essa si può scrivere e cancellare più volte.
3. Può essere nera, verde oppure bianca.
4. Si utilizza con gessi o pennarelli speciali.
5. È una superficie su cui si scrive per mostrare informazioni a più persone.

</details>

**Italiano (scheda madre)**: risposte accettate: lavagna, lavagne

1. Si trova in molti luoghi dove si impara.
2. Si appende al muro di molte stanze.
3. Ci si scrive sopra e poi si cancella per riscrivere.
4. Si usa con gessetti o pennarelli speciali.
5. Grande superficie su cui l'insegnante scrive davanti a tutta la classe.

**Inglese**: risposte accettate: blackboard, whiteboard, chalkboard, board

1. It is found in many places where people learn.
2. It is hung on the wall of many rooms.
3. You write on it and then wipe it clean to write again.
4. It is used with chalk or special markers.
5. A large surface the teacher writes on in front of the whole class.

**Spagnolo**: risposte accettate: pizarra, pizarrón, tablero

1. Está en muchos lugares donde se aprende.
2. Se cuelga en la pared de muchas habitaciones.
3. Se escribe encima y luego se borra para volver a escribir.
4. Se usa con tizas o rotuladores especiales.
5. Gran superficie en la que el profesor escribe delante de toda la clase.

**Portoghese (Brasile)**: risposte accettate: quadro, lousa, quadro-negro, quadro branco

1. Está presente em muitos lugares onde se aprende.
2. Costuma ficar na parede de muitas salas.
3. Escreve-se em cima e depois se apaga para escrever de novo.
4. Usa-se com giz ou canetas especiais.
5. Grande superfície onde o professor escreve diante de toda a turma.

**Francese**: risposte accettate: tableau, tableau noir, tableau blanc

1. On en trouve dans beaucoup de lieux où l'on apprend.
2. Cela s'accroche au mur de nombreuses pièces.
3. On écrit dessus, puis on efface pour réécrire.
4. Cela s'utilise avec de la craie ou des feutres spéciaux.
5. Grande surface sur laquelle l'enseignant écrit devant toute la classe.

**Tedesco**: risposte accettate: Tafel, Wandtafel, Schultafel

1. Man findet so etwas an vielen Orten, an denen gelernt wird.
2. Oft hängt so etwas an der Mauer eines Raumes.
3. Man schreibt darauf und wischt es danach wieder ab.
4. Man benutzt dazu Kreide oder spezielle Stifte.
5. Eine große Fläche, auf die die Lehrkraft vor der ganzen Klasse schreibt.

### 13. idrogeno: ✏️ Corretto

Difficoltà: difficile → **media** · è nel Daily

**Perché:** Conteneva numeri scritti («numero atomico uno», «un solo protone»). L'indizio 2 («componente dell'acqua») lasciava già solo due risposte. Il simbolo H e la formula H2O restano, ma solo nell'ultimo indizio, come gioco di ragionamento. Era segnato «difficile» ma è di media difficoltà.

<details><summary>Prima (italiano)</summary>

1. È molto abbondante nell'universo.
2. È un componente dell'acqua.
3. Può alimentare celle a combustibile.
4. È l'elemento con un solo protone nel nucleo.
5. Elemento chimico più leggero, di simbolo H e numero atomico uno.

</details>

**Italiano (scheda madre)**: risposte accettate: idrogeno

1. È presente in quasi tutto ciò che ci circonda.
2. Allo stato naturale è un gas incolore e senza odore.
3. Può alimentare celle a combustibile e motori puliti.
4. È l'elemento più diffuso dell'universo, presente nelle stelle.
5. È l'elemento più leggero di tutti, di simbolo H: la H di H2O.

**Inglese**: risposte accettate: hydrogen

1. It is present in almost everything around us.
2. In its natural state it is a colourless, odourless gas.
3. It can power fuel cells and clean engines.
4. It is the most widespread element in the universe, found in stars.
5. It is the lightest element of all, with the symbol H: the H in H2O.

**Spagnolo**: risposte accettate: hidrógeno

1. Está presente en casi todo lo que nos rodea.
2. En estado natural es un gas incoloro e inodoro.
3. Puede alimentar pilas de combustible y motores limpios.
4. Es el elemento más abundante del universo y está en las estrellas.
5. Es el elemento más ligero de todos, de símbolo H: la H de H2O.

**Portoghese (Brasile)**: risposte accettate: hidrogênio, hidrogénio

1. Está presente em quase tudo o que nos rodeia.
2. No estado natural é um gás incolor e inodoro.
3. Pode alimentar células de combustível e motores limpos.
4. É o elemento mais abundante do universo e está nas estrelas.
5. É o elemento mais leve de todos, de símbolo H: o H de H2O.

**Francese**: risposte accettate: hydrogène

1. C'est présent dans presque tout ce qui nous entoure.
2. À l'état naturel, c'est un gaz incolore et inodore.
3. Cela peut alimenter des piles à combustible et des moteurs propres.
4. C'est l'élément le plus abondant de l'univers, présent dans les étoiles.
5. C'est l'élément le plus léger de tous, de symbole H : le H de H2O.

**Tedesco**: risposte accettate: Wasserstoff

1. Es steckt in fast allem, was uns umgibt.
2. In natürlichem Zustand ist es ein farbloses und geruchloses Gas.
3. Es kann Brennstoffzellen und saubere Motoren antreiben.
4. Es ist das häufigste Element im Universum und kommt in Sternen vor.
5. Das leichteste aller Elemente, mit dem Symbol H: das H in H2O.

### 14. bilancia: ✏️ Corretto

Difficoltà: difficile → **facile** · è nel Daily

**Perché:** L'indizio 3 conteneva un numero («due piatti») ed era segnato «difficile» pur essendo facile. Il testo per il resto andava bene.

<details><summary>Prima (italiano)</summary>

1. Può essere digitale.
2. Si usa in cucina.
3. Può avere due piatti.
4. Serve per pesare oggetti.
5. Strumento utilizzato per misurare la massa o determinare il peso.

</details>

**Italiano (scheda madre)**: risposte accettate: bilancia, bilance

1. Può essere digitale.
2. Si usa spesso in cucina.
3. Si usa anche nei negozi e in farmacia.
4. Alcuni modelli hanno piatti appesi alle estremità di un'asta.
5. Strumento che serve a pesare.

**Inglese**: risposte accettate: scale, scales, balance

1. It can be digital.
2. It is often used in the kitchen.
3. It is also used in shops and pharmacies.
4. Some models have pans hanging from the ends of a beam.
5. An instrument used for weighing.

**Spagnolo**: risposte accettate: balanza, báscula

1. Puede ser digital.
2. Se usa a menudo en la cocina.
3. También se usa en tiendas y farmacias.
4. Algunos modelos tienen platillos colgados de los extremos de una barra.
5. Instrumento que sirve para pesar.

**Portoghese (Brasile)**: risposte accettate: balança

1. Pode ser digital.
2. É comum usar na cozinha.
3. Também se usa em lojas e farmácias.
4. Alguns modelos têm pratos pendurados nas pontas de uma haste.
5. Instrumento que serve para pesar.

**Francese**: risposte accettate: balance

1. Cela peut être numérique.
2. On s'en sert souvent en cuisine.
3. On s'en sert aussi dans les magasins et les pharmacies.
4. Certains modèles ont des plateaux suspendus aux extrémités d'une tige.
5. Instrument qui sert à mesurer le poids.

**Tedesco**: risposte accettate: Waage

1. Das Gerät kann digital sein.
2. Man benutzt so etwas oft in der Küche.
3. Auch in Geschäften und Apotheken kommt so etwas zum Einsatz.
4. Manche Modelle haben Schalen, die an den Enden eines Balkens hängen.
5. Ein Gerät, mit dem man das Gewicht von Dingen bestimmt.

### 15. ferro: ✏️ Corretto

Difficoltà: difficile → **media** · è nel Daily

**Perché:** Usava il simbolo «Fe» già al quarto indizio: in italiano, portoghese e francese «Fe» è l'inizio della parola stessa (ferro, fer), quindi la svela. I simboli chimici vanno bene, ma non quando sono la radice della risposta. La ruggine al primo indizio lasciava già pochissime risposte. Era segnato «difficile» ma è di media difficoltà.

<details><summary>Prima (italiano)</summary>

1. Può ossidarsi formando ruggine.
2. È presente nell'emoglobina.
3. È componente principale dell'acciaio.
4. Ha simbolo Fe.
5. Elemento metallico di simbolo Fe usato in numerose leghe.

</details>

**Italiano (scheda madre)**: risposte accettate: ferro

1. Si estrae dalle miniere.
2. È un metallo presente anche nel nostro corpo.
3. Una calamita attira questo metallo con forza.
4. All'umidità si copre di ruggine rossastra.
5. Metallo che fa da base all'acciaio e porta l'ossigeno nel sangue.

**Inglese**: risposte accettate: iron

1. It is extracted from mines.
2. It is a metal also found in our bodies.
3. A magnet strongly attracts this metal.
4. In damp conditions it becomes covered in reddish rust.
5. The metal that forms the basis of steel and carries oxygen in the blood.

**Spagnolo**: risposte accettate: hierro, fierro

1. Se extrae de las minas.
2. Es un metal que también está en nuestro cuerpo.
3. Un imán atrae con fuerza este metal.
4. Con la humedad se cubre de óxido rojizo.
5. El metal que forma la base del acero y lleva el oxígeno en la sangre.

**Portoghese (Brasile)**: risposte accettate: ferro

1. Extrai-se de minas.
2. É um metal que também está no nosso corpo.
3. Um ímã atrai este metal com força.
4. Com a umidade, cria uma camada de óxido avermelhado.
5. O metal que forma a base do aço e leva o oxigênio no sangue.

**Francese**: risposte accettate: fer

1. On l'extrait des mines.
2. C'est un métal présent aussi dans notre corps.
3. Un aimant attire fortement ce métal.
4. À l'humidité, cela se couvre de rouille rougeâtre.
5. Le métal qui forme la base de l'acier et transporte l'oxygène dans le sang.

**Tedesco**: risposte accettate: Eisen

1. Man gewinnt es in Bergwerken.
2. Es ist ein Metall, das auch in unserem Körper vorkommt.
3. Ein Magnet zieht dieses Metall stark an.
4. Bei Feuchtigkeit bildet sich darauf rötlicher Rost.
5. Das Metall, das die Grundlage von Stahl bildet und im Blut Sauerstoff transportiert.

### 16. calzolaio: ✏️ Corretto

Difficoltà: facile → **media**

**Perché:** Era segnato «facile» ma non lo è. L'indizio 5 diceva «l'artigiano» (maschile, mentre è accettato anche «calzolaia»). In tedesco, inglese e spagnolo la parola «scarpe» è la radice della risposta (Schuh-macher, shoe-maker, zapat-ero): in quelle lingue ho usato «calzature».

<details><summary>Prima (italiano)</summary>

1. Prolungo la vita di oggetti che sopportano il peso del corpo.
2. Lavoro spesso con cuoio, gomma e colla.
3. Posso sostituire una parte consumata senza rifare tutto l'oggetto.
4. Riparo tacchi e suole.
5. Sono l'artigiano che fabbrica o ripara scarpe.

</details>

**Italiano (scheda madre)**: risposte accettate: calzolaio, calzolai, calzolaia, calzolaie, ciabattino

1. Svolge un lavoro manuale in una piccola bottega.
2. Lavora spesso con colla, martello e materiali resistenti.
3. Allunga la vita di oggetti che sopportano tutto il peso del corpo.
4. Sostituisce tacchi e suole consumati.
5. Chi ripara o fabbrica scarpe per mestiere.

**Inglese**: risposte accettate: cobbler, shoemaker

1. This person does manual work in a small workshop.
2. This person often works with glue, a hammer and tough materials.
3. This person extends the life of items that carry the whole body's weight.
4. This person replaces worn heels and soles.
5. Someone whose trade is repairing or making footwear.

**Spagnolo**: risposte accettate: zapatero, zapatera

1. Hace un trabajo manual en un pequeño taller.
2. Trabaja a menudo con pegamento, martillo y materiales resistentes.
3. Alarga la vida de objetos que soportan todo el peso del cuerpo.
4. Cambia tacones y suelas gastados.
5. Persona que repara o fabrica calzado como oficio.

**Portoghese (Brasile)**: risposte accettate: sapateiro, sapateira

1. Faz um trabalho manual numa pequena oficina.
2. Trabalha muitas vezes com cola, martelo e materiais resistentes.
3. Prolonga a vida de objetos que suportam todo o peso do corpo.
4. Troca saltos e solas gastos.
5. Pessoa que conserta ou fabrica calçados como ofício.

**Francese**: risposte accettate: cordonnier, cordonnière

1. Ce métier se fait à la main dans un petit atelier.
2. On y travaille souvent avec de la colle, un marteau et des matériaux résistants.
3. Ce métier prolonge la vie d'objets qui supportent tout le poids du corps.
4. On y remplace les talons et les semelles usés.
5. Personne dont le métier est de réparer ou fabriquer des chaussures.

**Tedesco**: risposte accettate: Schuster, Schusterin, Schuhmacher, Schuhmacherin

1. Diese Person arbeitet von Hand in einer kleinen Werkstatt.
2. Oft wird mit Klebstoff, Hammer und robusten Materialien gearbeitet.
3. Dieser Beruf verlängert das Leben von Dingen, die das ganze Körpergewicht tragen.
4. Abgelaufene Absätze und Sohlen werden hier ersetzt.
5. Jemand, der beruflich Fußbekleidung repariert oder herstellt.

### 17. orologio: ✏️ Corretto

Difficoltà: facile · è nel Daily

**Perché:** Le lancette al terzo indizio lasciavano già quasi solo questa risposta, e i primi due indizi erano troppo corti. Ora la scala è più regolare.

<details><summary>Prima (italiano)</summary>

1. Può essere digitale.
2. Può essere appeso o indossato.
3. Può avere lancette.
4. Indica ore e minuti.
5. Strumento che indica il tempo.

</details>

**Italiano (scheda madre)**: risposte accettate: orologio, orologi, sveglia

1. Si trova in casa, in ufficio e anche per strada.
2. Lavora senza sosta, giorno e notte.
3. Può essere digitale, appeso al muro o da portare addosso.
4. Ha lancette che girano in tondo.
5. Serve a sapere che ore sono.

**Inglese**: risposte accettate: clock, watch, wristwatch, alarm clock

1. It is found at home, in the office and even in the street.
2. It works non-stop, day and night.
3. It can be digital, hang on a wall or be worn.
4. It has hands that go round and round.
5. It tells you what time it is.

**Spagnolo**: risposte accettate: reloj, relojes, despertador

1. Se encuentra en casa, en la oficina y también en la calle.
2. Trabaja sin parar, de día y de noche.
3. Puede ser digital, de pared o llevarse puesto.
4. Tiene manecillas que giran en círculo.
5. Sirve para saber qué hora es.

**Portoghese (Brasile)**: risposte accettate: relógio, relógios, despertador

1. Está em casa, no escritório e até na rua.
2. Trabalha sem parar, dia e noite.
3. Pode ser digital, ficar na parede ou acompanhar a pessoa.
4. Tem ponteiros que giram em círculo.
5. Serve para saber que horas são.

**Francese**: risposte accettate: horloge, montre, pendule, réveil

1. On en trouve à la maison, au bureau et même dans la rue.
2. Cela fonctionne sans arrêt, jour et nuit.
3. Cela peut être numérique, accroché au mur ou porté sur soi.
4. Des aiguilles y tournent en rond.
5. Cela sert à savoir quelle heure il est.

**Tedesco**: risposte accettate: Uhr, Uhren, Armbanduhr, Wecker

1. Man findet so etwas zu Hause, im Büro und auch auf der Straße.
2. Es arbeitet ohne Pause, Tag und Nacht.
3. Es kann digital sein, an einer Mauer hängen oder getragen werden.
4. Zeiger drehen sich darauf im Kreis.
5. Damit erfährt man, wie spät es ist.

### 18. bicchiere: ✏️ Corretto

Difficoltà: facile · è nel Daily

**Perché:** Parlava in prima persona con aggettivi maschili («fragile e trasparente oppure resistente e opaco» va bene, ma il resto no). I «millilitri» non valgono in ogni paese. In inglese e francese il materiale «vetro» è la risposta stessa (glass, verre): in quelle lingue non va mai nominato.

<details><summary>Prima (italiano)</summary>

1. Il mio contenuto cambia, ma il mio compito rimane lo stesso.
2. Posso essere fragile e trasparente oppure resistente e opaco.
3. La mia capacità si misura spesso in millilitri.
4. Nella mia forma più comune non ho né manico né stelo e mi si afferra attorno al corpo.
5. Sono il comune recipiente individuale, aperto, in cui versi l’acqua a tavola.

</details>

**Italiano (scheda madre)**: risposte accettate: bicchiere, bicchieri

1. Il contenuto cambia, ma il compito resta sempre lo stesso.
2. Esistono versioni fragili e trasparenti e versioni resistenti e colorate.
3. Sta in tavola accanto al piatto.
4. Di solito non ha manico né stelo e si afferra intorno al corpo.
5. Recipiente aperto in cui si versa l'acqua da bere a tavola.

**Inglese**: risposte accettate: glass, tumbler

1. Its contents change, but its job always stays the same.
2. Some versions are fragile and see-through, others sturdy and coloured.
3. It sits on the table next to the plate.
4. It usually has no handle or stem and is held around its body.
5. An open container into which drinking water is poured at the table.

**Spagnolo**: risposte accettate: vaso, vasos

1. El contenido cambia, pero su función siempre es la misma.
2. Hay versiones frágiles y transparentes, y otras resistentes y de colores.
3. Se pone en la mesa junto al plato.
4. Normalmente no tiene asa ni pie y se agarra por el cuerpo.
5. Recipiente abierto en el que se sirve el agua para beber en la mesa.

**Portoghese (Brasile)**: risposte accettate: copo, copos

1. O conteúdo muda, mas a função continua sempre a mesma.
2. Há versões frágeis e transparentes, e outras resistentes e coloridas.
3. Fica na mesa ao lado do prato.
4. Normalmente não tem asa nem pé e se segura pelo corpo.
5. Recipiente aberto em que se serve a água para beber à mesa.

**Francese**: risposte accettate: verre, verres, gobelet

1. Le contenu change, mais la fonction reste toujours la même.
2. Certains modèles sont fragiles et transparents, d'autres solides et colorés.
3. Cela se pose sur la table, à côté de l'assiette.
4. En général, sans anse ni pied, cela se tient par le corps.
5. Récipient ouvert dans lequel on sert l'eau à boire à table.

**Tedesco**: risposte accettate: Glas, Gläser, Trinkglas

1. Der Inhalt wechselt, aber die Aufgabe bleibt immer dieselbe.
2. Manche Modelle sind zerbrechlich und durchsichtig, andere robust und bunt.
3. Auf dem Tisch steht so etwas neben dem Teller.
4. Meist gibt es weder Henkel noch Stiel, man hält es am Körper.
5. Ein offenes Gefäß, in das man bei Tisch Wasser gießt.

### 19. entropia: ✏️ Corretto

Difficoltà: esperto

**Perché:** L'indizio 2 (termodinamica e teoria dell'informazione) e il 3 (sistema isolato) lasciavano già una o due risposte: troppo presto anche per un enigma esperto. Primo indizio più generale, il resto riordinato.

<details><summary>Prima (italiano)</summary>

1. Non coincide semplicemente con il caos.
2. Compare nella termodinamica e nella teoria dell’informazione.
3. In un sistema isolato tende a non diminuire.
4. È legata alla molteplicità dei microstati.
5. Misura collegata al numero di configurazioni microscopiche compatibili con uno stato macroscopico.

</details>

**Italiano (scheda madre)**: risposte accettate: entropia

1. È un concetto che compare nei libri di fisica.
2. Non coincide semplicemente con il caos.
3. Compare sia nello studio del calore sia nella teoria dell'informazione.
4. In un sistema isolato tende a non diminuire mai.
5. Misura legata al numero di configurazioni microscopiche compatibili con uno stato macroscopico.

**Inglese**: risposte accettate: entropy

1. It is a concept found in physics books.
2. It is not simply the same thing as chaos.
3. It appears both in the study of heat and in information theory.
4. In an isolated system it tends never to decrease.
5. A measure linked to the number of microscopic arrangements compatible with a macroscopic state.

**Spagnolo**: risposte accettate: entropía

1. Es un concepto que aparece en los libros de física.
2. No equivale simplemente al caos.
3. Aparece tanto en el estudio del calor como en la teoría de la información.
4. En un sistema aislado tiende a no disminuir nunca.
5. Medida ligada al número de configuraciones microscópicas compatibles con un estado macroscópico.

**Portoghese (Brasile)**: risposte accettate: entropia

1. É um conceito que aparece nos livros de física.
2. Não equivale simplesmente ao caos.
3. Aparece tanto no estudo do calor como na teoria da informação.
4. Num sistema isolado tende a nunca diminuir.
5. Medida ligada ao número de configurações microscópicas compatíveis com um estado macroscópico.

**Francese**: risposte accettate: entropie

1. C'est une notion qu'on rencontre dans les livres de physique.
2. Cela ne se confond pas simplement avec le chaos.
3. Cela apparaît dans l'étude de la chaleur comme dans la théorie de l'information.
4. Dans un système isolé, cela tend à ne jamais diminuer.
5. Grandeur liée au nombre de configurations microscopiques compatibles avec un état macroscopique.

**Tedesco**: risposte accettate: Entropie

1. Es ist ein Begriff, der in Physikbüchern vorkommt.
2. Es ist nicht einfach dasselbe wie Chaos.
3. Es taucht in der Wärmelehre und in der Informationstheorie auf.
4. In einem abgeschlossenen System nimmt es nie ab.
5. Ein Maß für die Zahl mikroskopischer Anordnungen, die zu einem makroskopischen Zustand passen.

### 20. epistemologia: ✏️ Corretto

Difficoltà: leggendario

**Perché:** Fatti giusti, ma il primo indizio («credenze e giustificazione») lasciava già solo due risposte. Nuovo primo indizio generale, gli altri spostati in ordine dal vago al preciso; tolto «Studia i criteri della conoscenza», quasi uguale alla definizione.

<details><summary>Prima (italiano)</summary>

1. Esamina il rapporto tra credenze e giustificazione.
2. Si interroga su ciò che possiamo sapere.
3. È centrale nella filosofia della scienza.
4. Studia i criteri della conoscenza.
5. Disciplina filosofica che studia natura, fondamenti e limiti della conoscenza.

</details>

**Italiano (scheda madre)**: risposte accettate: epistemologia, gnoseologia

1. È un campo di studio nato in tempi antichi.
2. Si interroga su ciò che possiamo davvero sapere.
3. È centrale nella filosofia della scienza.
4. Esamina il rapporto tra credenze e giustificazione.
5. Disciplina filosofica che studia natura, fondamenti e limiti della conoscenza.

**Inglese**: risposte accettate: epistemology

1. It is a field of study that began in ancient times.
2. It asks what we can truly know.
3. It is central to the philosophy of science.
4. It examines the relationship between beliefs and justification.
5. The branch of philosophy that studies the nature, foundations and limits of knowledge.

**Spagnolo**: risposte accettate: epistemología, gnoseología

1. Es un campo de estudio nacido en tiempos antiguos.
2. Se pregunta qué podemos saber realmente.
3. Es central en la filosofía de la ciencia.
4. Examina la relación entre creencias y justificación.
5. Rama de la filosofía que estudia la naturaleza, los fundamentos y los límites del conocimiento.

**Portoghese (Brasile)**: risposte accettate: epistemologia, gnosiologia

1. É um campo de estudo nascido em tempos antigos.
2. Pergunta o que podemos realmente saber.
3. É central na filosofia da ciência.
4. Examina a relação entre crenças e justificação.
5. Ramo da filosofia que estuda a natureza, os fundamentos e os limites do conhecimento.

**Francese**: risposte accettate: épistémologie, gnoséologie

1. C'est un domaine d'étude né il y a très longtemps.
2. Cela pose la question de ce que nous pouvons vraiment savoir.
3. C'est central en philosophie des sciences.
4. Cela examine le lien entre croyances et justification.
5. Branche de la philosophie qui étudie la nature, les fondements et les limites de la connaissance.

**Tedesco**: risposte accettate: Erkenntnistheorie, Epistemologie

1. Es ist ein Forschungsgebiet, das vor sehr langer Zeit entstand.
2. Es fragt, was wir wirklich wissen können.
3. In der Wissenschaftsphilosophie spielt es eine zentrale Rolle.
4. Es untersucht das Verhältnis von Überzeugungen und Rechtfertigung.
5. Teilgebiet der Philosophie, das Wesen, Grundlagen und Grenzen des Wissens untersucht.

## Prossimi passi

1. Leggi il campione e dimmi cosa cambiare: il tono, quanto sono difficili gli indizi, il portoghese.
2. Quando lo approvi, faccio lo stesso lavoro su tutto il catalogo, a gruppi, aggiornandoti ogni 5 enigmi come per questo campione.
3. I file stanno su un ramo a parte del repository Affinity. Il gioco pubblicato e `enigmi.json` non sono stati toccati.
