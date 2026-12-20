import 'dart:math';

/// Una mano di tre enigmi: l'apertura vale per tutte e tre le risposte.
/// I temi e la posizione delle risposte cambiano a ogni mano. Le piste
/// possono lasciare due ipotesi plausibili. Una sola risposta è definitiva.
class ManoBivio {
  final List<TemaBivio> _temi;
  final Random _caso;
  final List<int> _ordine = [0, 1, 2];
  final Set<int> _aperte = {};
  int _numero = 0, _punti = 0;
  int? _scelta;
  late int _segreta;

  ManoBivio({Random? caso, TemaBivio? evita})
      : _caso = caso ?? Random(),
        _temi = [...temiBivio] {
    _temi.shuffle(_caso);
    if (_temi.first == evita) {
      _temi.add(_temi.removeAt(0));
    }
    _prepara();
  }

  static const durata = 3;
  static const massimo = durata * 3;
  int get numero => _numero + 1;
  int get punti => _punti;
  int get valore => _aperte.isEmpty ? 3 : 4 - _aperte.length;
  bool get risposto => _scelta != null;
  bool get finita => risposto && numero == durata;
  bool get indovinata => _scelta == _segreta;
  bool get puoRispondere => _aperte.isNotEmpty && !risposto;
  TemaBivio get tema => _temi[_numero];
  bool aperta(int indice) => _aperte.contains(indice);
  String parola(int indice, int lingua) => tema.voci[_ordine[indice]].parola[lingua];
  String indizio(int indice, int lingua) =>
      tema.voci[_ordine[_segreta]].piste[indice][lingua];
  String? soluzione(int lingua) => risposto ? parola(_segreta, lingua) : null;

  // Per un indizio condiviso permettiamo di decidere consapevolmente
  // se rischiare la risposta o investire una stella in un'altra pista.
  bool get inBilico => _aperte.length == 1 && !risposto &&
      tema.voci.where((v) => v.piste[_aperte.first].first ==
          indizio(_aperte.first, 0)).length > 1;

  void _prepara() {
    _ordine.shuffle(_caso);
    _segreta = _caso.nextInt(_ordine.length);
    _aperte.clear();
    _scelta = null;
  }

  bool apri(int indice) {
    if (risposto || aperta(indice) || indice < 0 || indice >= 3) return false;
    _aperte.add(indice);
    return true;
  }

  bool rispondi(int indice) {
    if (!puoRispondere || indice < 0 || indice >= 3) return false;
    _scelta = indice;
    if (indovinata) _punti += valore;
    return true;
  }

  bool avanti() {
    if (!risposto || finita) return false;
    _numero++;
    _prepara();
    return true;
  }
}

class TemaBivio {
  final List<String> apertura;
  final List<VoceBivio> voci;
  const TemaBivio(this.apertura, this.voci);
}

class VoceBivio {
  final List<String> parola;
  final List<List<String>> piste;
  const VoceBivio(this.parola, this.piste);
}

// Stesso ordine di Lingua.supportate: it, en, es, pt, fr, de.
// La terna e i suoi indizi sono indivisibili, anche offline e quando il
// giocatore cambia lingua. Le piste sono sempre luogo, aspetto, uso.
const temiBivio = [
  TemaBivio(['Può essere digitale.', 'It can be digital.', 'Puede ser digital.', 'Pode ser digital.', 'Ça peut être numérique.', 'Es gibt mich auch digital.'], [
    VoceBivio(['Orologio','Clock','Reloj','Relógio','Horloge','Uhr'], [
      ['In cima a una torre','At the top of a tower','En lo alto de una torre','No alto de uma torre','En haut d’une tour','Oben auf einem Turm'],
      ['Un quadrante con un ago','A dial with a pointer','Una esfera con una aguja','Um mostrador com ponteiro','Un cadran à aiguille','Ein Zifferblatt mit Zeiger'],
      ['Seguo il passare dei minuti','I track the passing minutes','Marco el paso de los minutos','Marco a passagem dos minutos','Je marque les minutes','Ich zähle die Minuten'],
    ]),
    VoceBivio(['Bilancia','Scale','Báscula','Balança','Balance','Waage'], [
      ['In cucina','In the kitchen','En la cocina','Na cozinha','Dans la cuisine','In der Küche'],
      ['Un quadrante con un ago','A dial with a pointer','Una esfera con una aguja','Um mostrador com ponteiro','Un cadran à aiguille','Ein Zifferblatt mit Zeiger'],
      ['Controllo un valore durante una visita','I check a reading during a check-up','Mido un valor en una consulta','Meço um valor numa consulta','Je donne une mesure en consultation','Ich messe einen Wert beim Arzt'],
    ]),
    VoceBivio(['Termometro','Thermometer','Termómetro','Termômetro','Thermomètre','Thermometer'], [
      ['In farmacia','At the pharmacy','En la farmacia','Na farmácia','À la pharmacie','In der Apotheke'],
      ['Una colonnina colorata','A thin column of colour','Una columna de color','Uma coluna colorida','Une colonne colorée','Eine farbige Säule'],
      ['Controllo un valore durante una visita','I check a reading during a check-up','Mido un valor en una consulta','Meço um valor numa consulta','Je donne une mesure en consultation','Ich messe einen Wert beim Arzt'],
    ]),
  ]),
  TemaBivio(['Suono grazie alle corde.', 'Strings give me my voice.', 'Sueno gracias a mis cuerdas.', 'Minhas cordas me dão voz.', 'Mes cordes me donnent une voix.', 'Meine Saiten geben mir eine Stimme.'], [
    VoceBivio(['Chitarra','Guitar','Guitarra','Violão','Guitare','Gitarre'], [
      ['Accanto al falò','By a campfire','Junto a la hoguera','Perto da fogueira','Au coin du feu de camp','Am Lagerfeuer'],
      ['Spesso ho sei corde','I often have six strings','Suelo tener seis cuerdas','Costumo ter seis cordas','J’ai souvent six cordes','Ich habe oft sechs Saiten'],
      ['Premi le corde con le dita','You press the strings with your fingers','Presionas las cuerdas con los dedos','Você pressiona as cordas com os dedos','Tu appuies sur les cordes avec les doigts','Du drückst die Saiten mit den Fingern'],
    ]),
    VoceBivio(['Violino','Violin','Violín','Violino','Violon','Geige'], [
      ['In una sala da concerto','In a concert hall','En una sala de conciertos','Numa sala de concertos','Dans une salle de concert','Im Konzertsaal'],
      ['Un lungo manico di legno','A long wooden neck','Un largo mástil de madera','Um braço longo de madeira','Un long manche en bois','Ein langer Hals aus Holz'],
      ['Premi le corde con le dita','You press the strings with your fingers','Presionas las cuerdas con los dedos','Você pressiona as cordas com os dedos','Tu appuies sur les cordes avec les doigts','Du drückst die Saiten mit den Fingern'],
    ]),
    VoceBivio(['Pianoforte','Piano','Piano','Piano','Piano','Klavier'], [
      ['In una sala da concerto','In a concert hall','En una sala de conciertos','Numa sala de concertos','Dans une salle de concert','Im Konzertsaal'],
      ['Una fila di tasti bianchi e neri','A row of black and white keys','Teclas blancas y negras','Teclas brancas e pretas','Des touches noires et blanches','Schwarze und weiße Tasten'],
      ['Mi suoni anche con i pedali','You use my pedals too','También usas mis pedales','Você também usa meus pedais','On utilise aussi mes pédales','Du nutzt auch meine Pedale'],
    ]),
  ]),
  TemaBivio(['Porto luce nel buio.', 'I bring light into darkness.', 'Llevo luz a la oscuridad.', 'Levo luz à escuridão.', 'J’éclaire la nuit.', 'Ich bringe Licht ins Dunkel.'], [
    VoceBivio(['Candela','Candle','Vela','Vela','Bougie','Kerze'], [
      ['Sul tavolo a cena','On the dinner table','En la mesa al cenar','Na mesa do jantar','Sur la table du dîner','Auf dem Esstisch'],
      ['Una piccola fiamma','A small flame','Una pequeña llama','Uma pequena chama','Une petite flamme','Eine kleine Flamme'],
      ['Mi spegni con un soffio','Blow me out','Me apagas de un soplo','Você me apaga com um sopro','On m’éteint en soufflant','Du bläst mich aus'],
    ]),
    VoceBivio(['Lampada','Lamp','Lámpara','Lâmpada','Lampe','Lampe'], [
      ['Sul tavolo a cena','On the dinner table','En la mesa al cenar','Na mesa do jantar','Sur la table du dîner','Auf dem Esstisch'],
      ['Una sorgente elettrica','An electric light','Una luz eléctrica','Uma luz elétrica','Une lumière électrique','Ein elektrisches Licht'],
      ['Illumino la pagina che leggi','I light the page you read','Ilumino la página que lees','Ilumino a página que você lê','J’éclaire ta page','Ich beleuchte deine Buchseite'],
    ]),
    VoceBivio(['Faro','Lighthouse','Faro','Farol','Phare','Leuchtturm'], [
      ['Su una scogliera','On a cliff','En un acantilado','Num penhasco','Sur une falaise','Auf einer Klippe'],
      ['Una sorgente elettrica','An electric light','Una luz eléctrica','Uma luz elétrica','Une lumière électrique','Ein elektrisches Licht'],
      ['Guido i marinai','I guide sailors','Guío a los marineros','Guio os marinheiros','Je guide les marins','Ich leite Schiffe'],
    ]),
  ]),
  TemaBivio(['Mi indossi quando fa freddo.', 'You wear me in cold weather.', 'Me llevas cuando hace frío.', 'Você me usa no frio.', 'On me porte quand il fait froid.', 'Du trägst mich bei Kälte.'], [
    VoceBivio(['Guanto','Glove','Guante','Luva','Gant','Handschuh'], [
      ['In coppia nelle tasche','In pairs in your pockets','En pares en los bolsillos','Em pares nos bolsos','Par paire dans tes poches','Paarweise in der Tasche'],
      ['Cinque piccoli scomparti','Five small compartments','Cinco compartimentos','Cinco divisões','Cinq petits compartiments','Fünf kleine Fächer'],
      ['Mi infili senza avvolgermi','You slip me on without wrapping me','Me pones sin enrollarme','Você me veste sem me enrolar','On m’enfile sans m’enrouler','Du ziehst mich an,ohne mich zu wickeln'],
    ]),
    VoceBivio(['Sciarpa','Scarf','Bufanda','Cachecol','Écharpe','Schal'], [
      ['Vicino al viso','Near your face','Cerca de la cara','Perto do rosto','Près du visage','Nahe am Gesicht'],
      ['Una lunga striscia di lana','A long strip of wool','Una larga tira de lana','Uma longa faixa de lã','Une longue bande de laine','Ein langer Wollstreifen'],
      ['Mi avvolgi attorno al collo','You wrap me around your neck','Me enrollas al cuello','Você me enrola no pescoço','On m’enroule autour du cou','Du wickelst mich um den Hals'],
    ]),
    VoceBivio(['Cappello','Hat','Sombrero','Chapéu','Chapeau','Hut'], [
      ['Vicino al viso','Near your face','Cerca de la cara','Perto do rosto','Près du visage','Nahe am Gesicht'],
      ['Posso avere una tesa','I can have a brim','Puedo tener ala','Posso ter aba','Je peux avoir un bord','Ich kann eine Krempe haben'],
      ['Mi infili senza avvolgermi','You slip me on without wrapping me','Me pones sin enrollarme','Você me veste sem me enrolar','On m’enfile sans m’enrouler','Du ziehst mich an,ohne mich zu wickeln'],
    ]),
  ]),
  TemaBivio(['Ti porto lontano.', 'I take you far away.', 'Te llevo lejos.', 'Levo você para longe.', 'Je t’emmène loin.', 'Ich bringe dich weit weg.'], [
    VoceBivio(['Treno','Train','Tren','Trem','Train','Zug'], [
      ['Vicino alla stazione','Near the station','Cerca de la estación','Perto da estação','Près de la gare','In der Nähe des Bahnhofs'],
      ['Tanti finestrini in fila','Many windows in a row','Muchas ventanillas en fila','Muitas janelas em fila','Des fenêtres en enfilade','Viele Fenster in einer Reihe'],
      ['Seguo sempre i binari','I always follow the rails','Siempre sigo los raíles','Sigo sempre os trilhos','Je suis toujours les rails','Ich folge den Schienen'],
    ]),
    VoceBivio(['Aereo','Plane','Avión','Avião','Avion','Flugzeug'], [
      ['Oltre le nuvole','Above the clouds','Sobre las nubes','Acima das nuvens','Au-dessus des nuages','Über den Wolken'],
      ['Tanti finestrini in fila','Many windows in a row','Muchas ventanillas en fila','Muitas janelas em fila','Des fenêtres en enfilade','Viele Fenster in einer Reihe'],
      ['Decollo e atterro','I take off and land','Despego y aterrizo','Decolo e pouso','Je décolle et j’atterris','Ich starte und lande'],
    ]),
    VoceBivio(['Bicicletta','Bicycle','Bicicleta','Bicicleta','Vélo','Fahrrad'], [
      ['Vicino alla stazione','Near the station','Cerca de la estación','Perto da estação','Près de la gare','In der Nähe des Bahnhofs'],
      ['Due ruote e un manubrio','Two wheels and handlebars','Dos ruedas y un manillar','Duas rodas e um guidão','Deux roues et un guidon','Zwei Räder und ein Lenker'],
      ['Per partire devi pedalare','You pedal to set off','Pedaleas para arrancar','Você pedala para sair','Tu pédales pour démarrer','Zum Losfahren trittst du in die Pedale'],
    ]),
  ]),
  TemaBivio(['Raccolgo le tue idee.', 'I hold your ideas.', 'Guardo tus ideas.', 'Guardo suas ideias.', 'Je recueille tes idées.', 'Ich halte deine Ideen fest.'], [
    VoceBivio(['Penna','Pen','Bolígrafo','Caneta','Stylo','Kugelschreiber'], [
      ['Dentro un astuccio','In a school bag','En un estuche','Num estojo','Dans une trousse','Im Mäppchen'],
      ['Una punta sottile','A fine tip','Una punta fina','Uma ponta fina','Une pointe fine','Eine feine Spitze'],
      ['Lascio inchiostro sul foglio','I leave ink on paper','Dejo tinta en el papel','Deixo tinta no papel','Je laisse de l’encre sur le papier','Ich hinterlasse Tinte auf Papier'],
    ]),
    VoceBivio(['Matita','Pencil','Lápiz','Lápis','Crayon','Bleistift'], [
      ['Dentro un astuccio','In a school bag','En un estuche','Num estojo','Dans une trousse','Im Mäppchen'],
      ['Una mina di grafite','A graphite core','Una mina de grafito','Uma mina de grafite','Une mine de graphite','Eine Graphitmine'],
      ['Mi usi per disegnare a grafite','You use me for graphite sketches','Me usas para dibujar con grafito','Você me usa para desenhar com grafite','Je sers au dessin à la mine de plomb','Du nutzt mich für Graphitskizzen'],
    ]),
    VoceBivio(['Quaderno','Notebook','Cuaderno','Caderno','Cahier','Heft'], [
      ['Tra i libri nello zaino','Between books in a schoolbag','Entre libros en la mochila','Entre livros na mochila','Entre les livres du cartable','Zwischen Büchern im Rucksack'],
      ['Pagine a righe o a quadretti','Lined or squared pages','Páginas rayadas o cuadriculadas','Páginas pautadas ou quadriculadas','Pages lignées ou quadrillées','Linierte oder karierte Seiten'],
      ['Mi usi per disegnare a grafite','You use me for graphite sketches','Me usas para dibujar con grafito','Você me usa para desenhar com grafite','Je sers au dessin à la mine de plomb','Du nutzt mich für Graphitskizzen'],
    ]),
  ]),
];
