part of 'verbali_testimone.dart';

// Fascicoli integrati. Gli identificativi restano gli stessi cambiando lingua.
const _edizioni = {
  'en': [
    Verbale(
      id: 'rotta',
      titolo: 'A broken course',
      scena:
          'The admiral finds an empty display case in the chart room. What instrument is missing?',
      parola: 'compass',
      voci: [
        ('Nora', 'I saw the four cardinal points under the glass.'),
        ('Lino', 'By ten at night, the case was already empty.'),
        ('Enea', 'Even when I turned it, the needle swung back north.'),
        ('Ada', 'At ten at night the instrument was still in its case.'),
        ('Milo', 'It helped us navigate even without stars.'),
      ],
      documento: 'The photograph',
      prova:
          'The photo shows the compass inside its case. The clock behind it reads 9:55 pm. As usual, it is five minutes slow.',
      mente: 'Lino',
      spiegazione:
          'It was exactly ten when the picture was taken. The compass was still there, just as Ada said. Lino puts the theft too early.',
    ),
    Verbale(
      id: 'sipario',
      titolo: 'The last applause',
      scena:
          'At the glass theatre, someone swapped the magician’s timepiece. What was the original?',
      parola: 'hourglass',
      varianti: ['sand timer', 'sandglass'],
      voci: [
        ('Vera', 'We turned it upside down to restart the act.'),
        ('Ciro', 'Two glass bulbs met at a narrow waist.'),
        ('Tea', 'The original sand was red.'),
        ('Aldo', 'The last grain fell after exactly three minutes.'),
        ('Iris', 'The original sand was blue.'),
      ],
      documento: 'The stage notes',
      prova:
          'The seamstress wrote that the original sand was dyed to match the curtain. A swatch of its crimson velvet is sewn into the same notebook.',
      mente: 'Iris',
      spiegazione:
          'Crimson is a shade of red. Tea described the original. The blue sand Iris saw cannot have belonged to the magician.',
    ),
    Verbale(
      id: 'concerto',
      titolo: 'The secret concert',
      scena:
          'Two bridges span the canal. At midnight someone played a solo beneath one of them. On which instrument?',
      parola: 'violin',
      varianti: ['fiddle'],
      voci: [
        ('Livio', 'The music came from the Rose Bridge.'),
        ('Rina', 'The musician held it between her shoulder and chin.'),
        ('Omar', 'I saw her draw a bow across the strings.'),
        ('Vito', 'The music came from the Moon Bridge.'),
        ('Gina', 'The four strings were tuned to G, D, A and E.'),
      ],
      documento: 'The bridge records',
      prova:
          'The violinist played under a stone arch. The Rose Bridge is entirely wooden. The Moon Bridge has three granite arches.',
      mente: 'Livio',
      spiegazione:
          'Only the Moon Bridge has stone arches. Vito is telling the truth. Livio pointed to the wrong bridge.',
    ),
    Verbale(
      id: 'cornice',
      titolo: 'The empty frame',
      scena:
          'The restorer sealed two crates, A and B, then vanished. One holds what used to sit in the gilded frame. What was it?',
      parola: 'mirror',
      varianti: ['looking glass'],
      voci: [
        ('Eva', 'Stand in front of it and you see your face.'),
        ('Leo', 'The original is in crate B.'),
        ('Nina', 'The glass has a layer of silver on the back.'),
        ('Olga', 'The original is in crate A.'),
        ('Renzo', 'It reflects writing backwards.'),
      ],
      documento: 'The cargo manifest',
      prova:
          'The mirror weighs 8 kg. Both empty crates weigh 3 kg each. Sealed, A weighs 7 kg and B weighs 11 kg.',
      mente: 'Olga',
      spiegazione:
          'Subtract the 3 kg of each crate. A holds 4 kg and B exactly 8 kg. Only B could hold the mirror. Leo told the truth.',
    ),
    Verbale(
      id: 'vento',
      titolo: 'A message on the wind',
      scena:
          'At noon a signal rose from one of the citadel’s two roofs. Which toy carried it?',
      parola: 'kite',
      voci: [
        ('Alba', 'A paper diamond with a long tail.'),
        ('Dino', 'The wind kept it in the air.'),
        ('Ivo', 'The string led to the archive roof.'),
        ('Rosa', 'A girl let out string from a reel.'),
        ('Noè', 'The string led to the library roof.'),
      ],
      documento: 'The rooftop map',
      prova:
          'The reel was tied to the railing east of the tower. North is down on this map. The archive is on the right of the tower and the library on the left.',
      mente: 'Ivo',
      spiegazione:
          'Turn the map halfway around to put north at the top. On the right, to the east, is the library. Noè was right.',
    ),
  ],
  'fr': [
    Verbale(
      id: 'rotta',
      titolo: 'Le cap perdu',
      scena:
          'Dans la salle des cartes, l’amiral découvre une vitrine vide. Quel instrument manque à l’appel ?',
      parola: 'boussole',
      varianti: ['compas'],
      voci: [
        ('Nora', 'On voyait une rose des vents sous le verre.'),
        ('Lino', 'À 22 h, la vitrine était déjà vide.'),
        ('Enea', 'Même si je le tournais, l’aiguille revenait au nord.'),
        ('Ada', 'À 22 h, l’instrument était encore dans la vitrine.'),
        ('Milo', 'Il nous guidait même sans étoiles.'),
      ],
      documento: 'La photographie',
      prova:
          'Sur le cliché, la boussole est dans la vitrine. L’horloge du fond marque 21 h 55. Comme chaque soir, elle retarde de cinq minutes.',
      mente: 'Lino',
      spiegazione:
          'Il était exactement 22 h au moment du cliché. La boussole était toujours là, comme le dit Ada. Lino situe la disparition trop tôt.',
    ),
    Verbale(
      id: 'sipario',
      titolo: 'Les derniers bravos',
      scena:
          'Au théâtre de verre, on a remplacé l’objet qui chronométrait le numéro du magicien. Quel était l’original ?',
      parola: 'sablier',
      voci: [
        ('Vera', 'On le retournait pour reprendre le numéro.'),
        ('Ciro', 'Deux bulbes de verre se rejoignaient en un goulot étroit.'),
        ('Tea', 'Le sable d’origine était rouge.'),
        ('Aldo', 'Le dernier grain tombait au bout de trois minutes pile.'),
        ('Iris', 'Le sable d’origine était bleu.'),
      ],
      documento: 'Le carnet de scène',
      prova:
          'La couturière a noté que le sable d’origine avait été teint de la même couleur que le rideau. Un échantillon de ce velours cramoisi est cousu sur la page.',
      mente: 'Iris',
      spiegazione:
          'Le cramoisi est une nuance de rouge. Tea décrit l’original. Le sable bleu dont parle Iris ne peut pas être celui du magicien.',
    ),
    Verbale(
      id: 'concerto',
      titolo: 'Le concert clandestin',
      scena:
          'Deux ponts enjambent le canal. À minuit, sous l’un des deux, quelqu’un a joué un solo. De quel instrument ?',
      parola: 'violon',
      voci: [
        ('Livio', 'La musique venait du pont des Roses.'),
        ('Rina', 'La musicienne le tenait entre son épaule et son menton.'),
        ('Omar', 'J’ai vu passer l’archet sur les cordes.'),
        ('Vito', 'La musique venait du pont de la Lune.'),
        ('Gina', 'Les quatre cordes étaient accordées en sol, ré, la et mi.'),
      ],
      documento: 'Le registre des ponts',
      prova:
          'La violoniste jouait sous une arche en pierre. Le pont des Roses est entièrement en bois. Celui de la Lune a trois arches en granit.',
      mente: 'Livio',
      spiegazione:
          'Seul le pont de la Lune a des arches en pierre. Vito dit vrai. Livio indique le mauvais pont.',
    ),
    Verbale(
      id: 'cornice',
      titolo: 'Le cadre vide',
      scena:
          'Le restaurateur a scellé deux caisses, A et B, avant de disparaître. L’une contient ce qui ornait le cadre doré. De quel objet s’agit-il ?',
      parola: 'miroir',
      varianti: ['glace'],
      voci: [
        ('Eva', 'On y voit son visage quand on se place devant.'),
        ('Leo', 'L’original est dans la caisse B.'),
        ('Nina', 'Le dos de la vitre est recouvert d’argent.'),
        ('Olga', 'L’original est dans la caisse A.'),
        ('Renzo', 'Les mots s’y reflètent à l’envers.'),
      ],
      documento: 'Le bordereau de chargement',
      prova:
          'Le miroir pèse 8 kg. Chaque caisse vide pèse 3 kg. Une fois scellées, la caisse A pèse 7 kg et la B, 11 kg.',
      mente: 'Olga',
      spiegazione:
          'En retirant les 3 kg de chaque caisse, il reste 4 kg dans A et 8 kg dans B. Seule B peut contenir le miroir. Leo dit vrai.',
    ),
    Verbale(
      id: 'vento',
      titolo: 'Un message au vent',
      scena:
          'À midi, un signal s’est élevé de l’un des deux toits de la citadelle. Quel jouet a servi à l’envoyer ?',
      parola: 'cerf-volant',
      varianti: ['cerf volant', 'cerfvolant'],
      voci: [
        ('Alba', 'Un losange en papier avec une longue queue.'),
        ('Dino', 'Le vent le gardait en l’air.'),
        ('Ivo', 'Le fil partait du toit des archives.'),
        ('Rosa', 'Une petite fille déroulait le fil d’une bobine.'),
        ('Noè', 'Le fil partait du toit de la bibliothèque.'),
      ],
      documento: 'Le plan des toits',
      prova:
          'La bobine était fixée à la rambarde à l’est de la tour. Sur le plan, le nord est en bas. Les archives se trouvent à droite de la tour, la bibliothèque à gauche.',
      mente: 'Ivo',
      spiegazione:
          'Fais un demi-tour avec le plan pour remettre le nord en haut. À droite, à l’est, se trouve la bibliothèque. Noè avait vu juste.',
    ),
  ],
  'es': [
    Verbale(
      id: 'rotta',
      titolo: 'El rumbo perdido',
      scena:
          'El almirante encuentra una vitrina vacía en la sala de cartas náuticas. ¿Qué instrumento falta?',
      parola: 'brújula',
      varianti: ['compás'],
      voci: [
        ('Nora', 'Bajo el cristal se veía una rosa de los vientos.'),
        ('Lino', 'A las diez de la noche la vitrina ya estaba vacía.'),
        ('Enea', 'Aunque lo giraba, la aguja volvía a apuntar al norte.'),
        ('Ada', 'A las diez de la noche el instrumento seguía en la vitrina.'),
        ('Milo', 'Nos orientaba incluso sin estrellas.'),
      ],
      documento: 'La fotografía',
      prova:
          'La foto muestra la brújula en la vitrina. El reloj del fondo marca las 21:55 y, como cada noche, lleva cinco minutos de retraso.',
      mente: 'Lino',
      spiegazione:
          'Eran las diez en punto cuando se hizo la foto. La brújula seguía allí, como recuerda Ada. Lino adelanta la desaparición.',
    ),
    Verbale(
      id: 'sipario',
      titolo: 'El último aplauso',
      scena:
          'En el teatro de cristal han cambiado el objeto con el que el mago medía el tiempo. ¿Cuál era el original?',
      parola: 'reloj de arena',
      varianti: ['reloj arena'],
      voci: [
        ('Vera', 'Le dábamos la vuelta para repetir el número.'),
        ('Ciro', 'Dos bulbos de vidrio se unían por un paso muy estrecho.'),
        ('Tea', 'La arena original era roja.'),
        ('Aldo', 'El último grano caía a los tres minutos exactos.'),
        ('Iris', 'La arena original era azul.'),
      ],
      documento: 'El cuaderno de escena',
      prova:
          'La costurera anotó que el color de la arena original era idéntico al del telón. En la página hay una muestra del terciopelo carmesí del telón.',
      mente: 'Iris',
      spiegazione:
          'El carmesí es un tono de rojo. Tea describe el original. La arena azul que menciona Iris no puede ser la del mago.',
    ),
    Verbale(
      id: 'concerto',
      titolo: 'El concierto clandestino',
      scena:
          'Dos puentes cruzan el canal. A medianoche alguien interpretó un solo bajo uno de ellos. ¿Con qué instrumento?',
      parola: 'violín',
      voci: [
        ('Livio', 'La música venía del puente de las Rosas.'),
        ('Rina', 'La intérprete lo sostenía entre el hombro y la barbilla.'),
        ('Omar', 'Vi pasar el arco por las cuerdas.'),
        ('Vito', 'La música venía del puente de la Luna.'),
        ('Gina', 'Las cuatro cuerdas estaban afinadas en sol, re, la y mi.'),
      ],
      documento: 'El registro de puentes',
      prova:
          'La violinista tocó bajo un arco de piedra. El puente de las Rosas es todo de madera. El de la Luna tiene tres arcos de granito.',
      mente: 'Livio',
      spiegazione:
          'Solo el puente de la Luna tiene arcos de piedra. Vito dice la verdad. Livio señala el puente equivocado.',
    ),
    Verbale(
      id: 'cornice',
      titolo: 'El marco vacío',
      scena:
          'El restaurador selló dos cajas, A y B, antes de desaparecer. Una contiene la pieza que adornaba el marco dorado. ¿Cuál era?',
      parola: 'espejo',
      voci: [
        ('Eva', 'Si te pones delante, ves tu cara.'),
        ('Leo', 'El original está en la caja B.'),
        ('Nina', 'La parte trasera del cristal lleva una capa de plata.'),
        ('Olga', 'El original está en la caja A.'),
        ('Renzo', 'Refleja las palabras al revés.'),
      ],
      documento: 'El albarán',
      prova:
          'El espejo pesa 8 kg. Cada caja vacía pesa 3 kg. Una vez selladas, la caja A pesa 7 kg y la B pesa 11 kg.',
      mente: 'Olga',
      spiegazione:
          'Si restas los 3 kg de cada caja, quedan 4 kg en A y 8 kg en B. Solo B puede contener el espejo. Leo dice la verdad.',
    ),
    Verbale(
      id: 'vento',
      titolo: 'Un mensaje en el viento',
      scena:
          'A mediodía, una señal se elevó desde una de las dos azoteas de la ciudadela. ¿Qué juguete usaron para enviarla?',
      parola: 'cometa',
      varianti: ['papalote', 'barrilete', 'volantín'],
      voci: [
        ('Alba', 'Era un rombo de papel con una cola larga.'),
        ('Dino', 'El viento lo mantenía en el aire.'),
        ('Ivo', 'El hilo salía de la azotea del archivo.'),
        ('Rosa', 'Una niña soltaba hilo de un carrete.'),
        ('Noè', 'El hilo salía de la azotea de la biblioteca.'),
      ],
      documento: 'El plano de las azoteas',
      prova:
          'El carrete estaba sujeto a la barandilla al este de la torre. En el plano, el norte apunta hacia abajo. El archivo está a la derecha de la torre y la biblioteca a la izquierda.',
      mente: 'Ivo',
      spiegazione:
          'Gira el plano media vuelta para situar el norte arriba. A la derecha, al este, está la biblioteca. Noè tenía razón.',
    ),
  ],
  'pt': [
    Verbale(
      id: 'rotta',
      titolo: 'O rumo perdido',
      scena:
          'O almirante encontra uma vitrine vazia na sala de cartas náuticas. Qual instrumento desapareceu?',
      parola: 'bússola',
      voci: [
        ('Nora', 'Sob o vidro havia uma rosa dos ventos.'),
        ('Lino', 'Às dez da noite, a vitrine já estava vazia.'),
        (
          'Enea',
          'Por mais que eu girasse o objeto, a agulha voltava a apontar para o norte.'
        ),
        ('Ada', 'Às dez da noite o instrumento ainda estava na vitrine.'),
        ('Milo', 'Ele nos orientava mesmo sem estrelas no céu.'),
      ],
      documento: 'A fotografia',
      prova:
          'Na foto, a bússola está na vitrine. O relógio ao fundo marca 21h55 e, como todas as noites, está cinco minutos atrasado.',
      mente: 'Lino',
      spiegazione:
          'Eram dez horas em ponto quando a foto foi tirada. A bússola ainda estava lá, como diz Ada. Lino antecipou o desaparecimento.',
    ),
    Verbale(
      id: 'sipario',
      titolo: 'O último aplauso',
      scena:
          'No teatro de vidro, trocaram o objeto que o mágico usava para medir o tempo. Qual era o original?',
      parola: 'ampulheta',
      varianti: ['relógio de areia'],
      voci: [
        (
          'Vera',
          'Para repetir o número, virávamos o objeto de cabeça para baixo.'
        ),
        ('Ciro', 'Dois bulbos de vidro se uniam por uma passagem estreita.'),
        ('Tea', 'A areia original era vermelha.'),
        ('Aldo', 'O último grão caía em exatos três minutos.'),
        ('Iris', 'A areia original era azul.'),
      ],
      documento: 'O caderno de cena',
      prova:
          'A costureira anotou que a areia original era tingida da mesma cor da cortina. Na página há uma amostra daquele veludo carmesim.',
      mente: 'Iris',
      spiegazione:
          'Carmesim é um tom de vermelho. Tea descreveu a peça original. A areia azul de que fala Iris não pode ser a do mágico.',
    ),
    Verbale(
      id: 'concerto',
      titolo: 'O concerto secreto',
      scena:
          'Duas pontes cruzam o canal. À meia-noite alguém tocou um solo sob uma delas. Com qual instrumento?',
      parola: 'violino',
      voci: [
        ('Livio', 'A música vinha da ponte das Rosas.'),
        ('Rina', 'A musicista o segurava entre o ombro e o queixo.'),
        ('Omar', 'Vi o arco deslizar pelas cordas.'),
        ('Vito', 'A música vinha da ponte da Lua.'),
        ('Gina', 'As quatro cordas estavam afinadas em sol, ré, lá e mi.'),
      ],
      documento: 'O registro das pontes',
      prova:
          'A violinista tocou sob um arco de pedra. A ponte das Rosas é toda de madeira. A da Lua tem três arcos de granito.',
      mente: 'Livio',
      spiegazione:
          'Só a ponte da Lua tem arcos de pedra. Vito diz a verdade. Livio indicou a ponte errada.',
    ),
    Verbale(
      id: 'cornice',
      titolo: 'A moldura vazia',
      scena:
          'O restaurador lacrou duas caixas, A e B, e desapareceu. Uma delas guarda a peça que estava na moldura dourada. Que peça é essa?',
      parola: 'espelho',
      voci: [
        ('Eva', 'Quem fica diante dele vê o próprio rosto.'),
        ('Leo', 'O original está na caixa B.'),
        ('Nina', 'O vidro tem uma camada de prata na parte de trás.'),
        ('Olga', 'O original está na caixa A.'),
        ('Renzo', 'As palavras aparecem invertidas no reflexo.'),
      ],
      documento: 'A lista de carga',
      prova:
          'O espelho pesa 8 kg. Cada caixa vazia pesa 3 kg. Depois de lacradas, a caixa A pesa 7 kg e a B pesa 11 kg.',
      mente: 'Olga',
      spiegazione:
          'Descontando os 3 kg de cada caixa, sobram 4 kg em A e exatamente 8 kg em B. Só B pode conter o espelho. Leo disse a verdade.',
    ),
    Verbale(
      id: 'vento',
      titolo: 'Um recado ao vento',
      scena:
          'Ao meio-dia um sinal subiu de um dos dois terraços da cidadela. Que brinquedo enviou o sinal?',
      parola: 'pipa',
      varianti: ['papagaio', 'papagaio de papel', 'raia', 'pandorga'],
      voci: [
        ('Alba', 'Era um losango de papel com uma cauda longa.'),
        ('Dino', 'O vento mantinha o brinquedo no ar.'),
        ('Ivo', 'A linha saía do terraço do arquivo.'),
        ('Rosa', 'Uma menina soltava a linha de um carretel.'),
        ('Noè', 'A linha saía do terraço da biblioteca.'),
      ],
      documento: 'A planta dos terraços',
      prova:
          'O carretel estava preso à grade a leste da torre. Na planta, o norte fica embaixo. O arquivo fica à direita da torre e a biblioteca à esquerda.',
      mente: 'Ivo',
      spiegazione:
          'Gire a planta meia volta para pôr o norte no alto. À direita, a leste, fica a biblioteca. Noè tinha razão.',
    ),
  ],
  'de': [
    Verbale(
      id: 'rotta',
      titolo: 'Vom Kurs abgekommen',
      scena:
          'Im Kartenraum entdeckt der Admiral eine leere Vitrine. Welches Instrument fehlt?',
      parola: 'kompass',
      voci: [
        ('Nora', 'Unter dem Glas sah ich eine Windrose.'),
        ('Lino', 'Um 22 Uhr war die Vitrine schon leer.'),
        (
          'Enea',
          'Wie ich es auch drehte, die Nadel zeigte wieder nach Norden.'
        ),
        ('Ada', 'Um 22 Uhr lag das Instrument noch in der Vitrine.'),
        ('Milo', 'Damit fanden wir uns auch ohne Sterne zurecht.'),
      ],
      documento: 'Das Foto',
      prova:
          'Auf dem Foto liegt der Kompass in der Vitrine. Die Uhr im Hintergrund zeigt 21.55 Uhr. Wie jeden Abend geht sie fünf Minuten nach.',
      mente: 'Lino',
      spiegazione:
          'Es war genau 22 Uhr, als das Foto entstand. Der Kompass war noch da, wie Ada sagt. Lino setzt den Diebstahl zu früh an.',
    ),
    Verbale(
      id: 'sipario',
      titolo: 'Der letzte Applaus',
      scena:
          'Im Glastheater hat jemand den Zeitmesser des Zauberers ausgetauscht. Was war das Original?',
      parola: 'sanduhr',
      voci: [
        ('Vera', 'Vor der nächsten Nummer drehten wir sie um.'),
        ('Ciro', 'Zwei Glaskolben waren über eine Engstelle verbunden.'),
        ('Tea', 'Der ursprüngliche Sand war rot.'),
        ('Aldo', 'Nach genau drei Minuten fiel das letzte Korn.'),
        ('Iris', 'Der ursprüngliche Sand war blau.'),
      ],
      documento: 'Das Bühnenbuch',
      prova:
          'Die Schneiderin schrieb, der ursprüngliche Sand sei passend zum Vorhang gefärbt worden. Auf der Seite ist ein Stück des karminroten Samts eingenäht.',
      mente: 'Iris',
      spiegazione:
          'Der Stoff ist rot. Tea beschreibt das Original. Der blaue Sand, von dem Iris spricht, kann nicht aus der Sanduhr des Zauberers stammen.',
    ),
    Verbale(
      id: 'concerto',
      titolo: 'Das geheime Konzert',
      scena:
          'Zwei Brücken führen über den Kanal. Um Mitternacht spielte jemand unter einer davon ein Solo. Auf welchem Instrument?',
      parola: 'geige',
      varianti: ['violine'],
      voci: [
        ('Livio', 'Die Musik kam von der Rosenbrücke.'),
        ('Rina', 'Die Musikerin hielt es zwischen Schulter und Kinn.'),
        ('Omar', 'Ich sah den Bogen über die Saiten streichen.'),
        ('Vito', 'Die Musik kam von der Mondbrücke.'),
        ('Gina', 'Die vier Saiten waren auf G, D, A und E gestimmt.'),
      ],
      documento: 'Das Brückenregister',
      prova:
          'Die Geigerin spielte unter einem Steinbogen. Die Rosenbrücke ist ganz aus Holz. Die Mondbrücke hat drei Granitbögen.',
      mente: 'Livio',
      spiegazione:
          'Nur die Mondbrücke hat Steinbögen. Vito sagt die Wahrheit. Livio nennt die falsche Brücke.',
    ),
    Verbale(
      id: 'cornice',
      titolo: 'Der leere Rahmen',
      scena:
          'Der Restaurator versiegelte zwei Kisten, A und B, und verschwand. In einer liegt das Original aus dem Goldrahmen. Was war darin?',
      parola: 'spiegel',
      voci: [
        ('Eva', 'Wer davor steht, sieht das eigene Gesicht.'),
        ('Leo', 'Das Original liegt in Kiste B.'),
        ('Nina', 'Auf der Rückseite des Glases ist eine Silberschicht.'),
        ('Olga', 'Das Original liegt in Kiste A.'),
        ('Renzo', 'Darin sieht man Schrift verkehrt herum.'),
      ],
      documento: 'Die Ladeliste',
      prova:
          'Der Spiegel wiegt 8 kg. Die leeren Kisten wiegen je 3 kg. Versiegelt wiegt Kiste A nun 7 kg und Kiste B 11 kg.',
      mente: 'Olga',
      spiegazione:
          'Zieht man jeweils 3 kg ab, bleiben in A noch 4 kg und in B genau 8 kg. Nur in B kann der Spiegel liegen. Leo sagt die Wahrheit.',
    ),
    Verbale(
      id: 'vento',
      titolo: 'Post im Wind',
      scena:
          'Mittags stieg von einem der beiden Dächer der Zitadelle ein Signal auf. Welches Spielzeug kam dafür zum Einsatz?',
      parola: 'drachen',
      varianti: ['flugdrachen', 'papierdrachen'],
      voci: [
        ('Alba', 'Eine Raute aus Papier mit einem langen Schwanz.'),
        ('Dino', 'Der Wind hielt es in der Luft.'),
        ('Ivo', 'Die Schnur kam vom Dach des Archivs.'),
        ('Rosa', 'Ein Mädchen wickelte die Schnur von einer Rolle ab.'),
        ('Noè', 'Die Schnur kam vom Dach der Bibliothek.'),
      ],
      documento: 'Der Dachplan',
      prova:
          'Die Rolle war am Geländer östlich des Turms befestigt. Auf dem Plan ist Norden unten. Das Archiv liegt rechts vom Turm und die Bibliothek links.',
      mente: 'Ivo',
      spiegazione:
          'Drehe den Plan um eine halbe Umdrehung. Norden ist jetzt oben und die Bibliothek rechts, also im Osten. Noè hatte recht.',
    ),
  ],
};

const _dizionario = {
  'Il testimone bugiardo': {
    'en': 'The lying witness',
    'fr': 'Le témoin qui ment',
    'es': 'El testigo que miente',
    'pt': 'A testemunha que mente',
    'de': 'Der falsche Zeuge'
  },
  'Casi speciali': {
    'en': 'Special cases',
    'fr': 'Dossiers spéciaux',
    'es': 'Casos especiales',
    'pt': 'Casos especiais',
    'de': 'Sonderfälle'
  },
  'Trova la parola e smaschera chi mente.': {
    'en': 'Find the word and expose the liar.',
    'fr': 'Trouve le mot et démasque la personne qui ment.',
    'es': 'Encuentra la palabra y descubre quién miente.',
    'pt': 'Descubra a palavra e quem está mentindo.',
    'de': 'Finde das Wort und entlarve die Lüge.'
  },
  '{n} lettere': {
    'en': '{n} letters',
    'fr': '{n} lettres',
    'es': '{n} letras',
    'pt': '{n} letras',
    'de': '{n} Buchstaben'
  },
  'Inizia con {lettera}': {
    'en': 'Starts with {lettera}',
    'fr': 'Commence par {lettera}',
    'es': 'Empieza por {lettera}',
    'pt': 'Começa com {lettera}',
    'de': 'Beginnt mit {lettera}'
  },
  '{nome} dice la verità. Rileggi la prova.': {
    'en': '{nome} told the truth. Check the evidence again.',
    'fr': '{nome} dit vrai. Relis la pièce à conviction.',
    'es': '{nome} dice la verdad. Revisa la prueba.',
    'pt': '{nome} diz a verdade. Releia a prova.',
    'de': '{nome} sagt die Wahrheit. Prüfe den Beleg erneut.'
  },
  'Risolto': {
    'en': 'Solved',
    'fr': 'Résolu',
    'es': 'Resuelto',
    'pt': 'Resolvido',
    'de': 'Gelöst'
  },
  'Da indagare': {
    'en': 'Unopened',
    'fr': 'À examiner',
    'es': 'Sin investigar',
    'pt': 'A investigar',
    'de': 'Offen'
  },
  'Chiudi tastiera': {
    'en': 'Hide keyboard',
    'fr': 'Masquer le clavier',
    'es': 'Ocultar teclado',
    'pt': 'Ocultar teclado',
    'de': 'Tastatur schließen'
  },
  'Chi mente? Tocca una deposizione.': {
    'en': 'Who lied? Tap a statement.',
    'fr': 'Qui ment ? Choisis une déposition.',
    'es': '¿Quién miente? Toca una declaración.',
    'pt': 'Quem mente? Toque em um depoimento.',
    'de': 'Wer lügt? Wähle eine Aussage.'
  },
  'Cinque testimoni. Uno solo mente.': {
    'en': 'Five witnesses. Only one lied.',
    'fr': 'Cinq témoins. Un seul mensonge.',
    'es': 'Cinco testigos. Solo uno miente.',
    'pt': 'Cinco testemunhas. Uma só mentira.',
    'de': 'Fünf Aussagen. Nur eine ist falsch.'
  },
  'Rigioca il caso': {
    'en': 'Replay this case',
    'fr': 'Rejouer ce dossier',
    'es': 'Repetir el caso',
    'pt': 'Jogar o caso de novo',
    'de': 'Fall erneut spielen'
  },
  'Caso risolto · {nome} ha mentito': {
    'en': 'Case closed · {nome} lied',
    'fr': 'Affaire résolue · {nome} a menti',
    'es': 'Caso resuelto · {nome} mintió',
    'pt': 'Caso resolvido · {nome} mentiu',
    'de': 'Fall gelöst · {nome} hat gelogen'
  },
  'La parola scomparsa': {
    'en': 'The missing word',
    'fr': 'Le mot disparu',
    'es': 'La palabra perdida',
    'pt': 'A palavra perdida',
    'de': 'Das fehlende Wort'
  },
  'Scagionato': {
    'en': 'Cleared',
    'fr': 'Hors de cause',
    'es': 'Descartado',
    'pt': 'Inocente',
    'de': 'Entlastet'
  },
  'Quale oggetto?': {
    'en': 'Which object?',
    'fr': 'Quel objet ?',
    'es': '¿Qué objeto?',
    'pt': 'Qual objeto?',
    'de': 'Welcher Gegenstand?'
  },
  'Prossimo caso': {
    'en': 'Next case',
    'fr': 'Dossier suivant',
    'es': 'Siguiente caso',
    'pt': 'Próximo caso',
    'de': 'Nächster Fall'
  },
  'Scegli chi mente': {
    'en': 'Pick the liar',
    'fr': 'Qui ment ?',
    'es': 'Elige quién miente',
    'pt': 'Escolha quem mente',
    'de': 'Wer lügt?'
  },
  'Accusa {nome}': {
    'en': 'Accuse {nome}',
    'fr': 'Accuser {nome}',
    'es': 'Acusar a {nome}',
    'pt': 'Acusar {nome}',
    'de': '{nome} beschuldigen'
  },
  'Scegli un caso': {
    'en': 'Choose a case',
    'fr': 'Choisir un dossier',
    'es': 'Elegir un caso',
    'pt': 'Escolher um caso',
    'de': 'Fall wählen'
  },
};
