/// Contenuti del gioco nella lingua del giocatore (QA dicembre 2026).
///
/// Molti dati del gioco sono legati alla parola italiana di un enigma (temi.json,
/// categorie, difficoltà vere dal server): con il catalogo in un'altra lingua
/// `e.parola` è «garlic» o «Knoblauch», quindi qui si risale sempre all'italiano.
/// I nomi dei temi restano chiavi italiane (missioni, costellazioni salvate):
/// si traducono solo quando si mostrano, con [nomeTema].
library;

import 'package:motore_gioco/motore_gioco.dart';

import 'lingua.dart';

extension ParolaItaliana on Enigma {
  /// La parola italiana dell'enigma, qualunque sia la lingua in cui si gioca.
  String get parolaIt {
    if (lingua == 'it') return parola;
    final acc = lingue['it']?['accettate'];
    return acc is List && acc.isNotEmpty ? acc.first.toString().trim().toLowerCase() : parola;
  }
}

/// Il nome di un tema (chiave italiana di temi.json) nella lingua del giocatore.
String nomeTema(String tema) {
  final l = Lingua.codice.value;
  if (l == 'it') return tema;
  return _temi[tema]?[l] ?? tr(tema);
}

const _temi = <String, Map<String, String>>{
  'Animali di casa e del bosco': {'en': 'Pets and woodland animals', 'es': 'Animales de casa y del bosque', 'pt': 'Animais de casa e da floresta', 'fr': 'Animaux de la maison et des bois', 'de': 'Haus- und Waldtiere'},
  'Bagno e pulizia': {'en': 'Bathroom and cleaning', 'es': 'Baño y limpieza', 'pt': 'Banheiro e limpeza', 'fr': 'Salle de bain et ménage', 'de': 'Bad und Sauberkeit'},
  'Cielo, luce e orientamento': {'en': 'Sky, light and finding your way', 'es': 'Cielo, luz y orientación', 'pt': 'Céu, luz e orientação', 'fr': 'Ciel, lumière et orientation', 'de': 'Himmel, Licht und Orientierung'},
  'Colazione e cose dolci': {'en': 'Breakfast and sweet things', 'es': 'Desayuno y cosas dulces', 'pt': 'Café da manhã e doces', 'fr': 'Petit-déjeuner et douceurs', 'de': 'Frühstück und Süßes'},
  'Emozioni e sentimenti': {'en': 'Emotions and feelings', 'es': 'Emociones y sentimientos', 'pt': 'Emoções e sentimentos', 'fr': 'Émotions et sentiments', 'de': 'Gefühle und Emotionen'},
  'Fiumi e acque': {'en': 'Rivers and waters', 'es': 'Ríos y aguas', 'pt': 'Rios e águas', 'fr': 'Fleuves et eaux', 'de': 'Flüsse und Gewässer'},
  'Grandi città': {'en': 'Great cities', 'es': 'Grandes ciudades', 'pt': 'Grandes cidades', 'fr': 'Grandes villes', 'de': 'Große Städte'},
  'Idee della scienza e del pensiero': {'en': 'Ideas from science and thought', 'es': 'Ideas de la ciencia y del pensamiento', 'pt': 'Ideias da ciência e do pensamento', 'fr': 'Idées de la science et de la pensée', 'de': 'Ideen aus Wissenschaft und Denken'},
  'Libri e cultura': {'en': 'Books and culture', 'es': 'Libros y cultura', 'pt': 'Livros e cultura', 'fr': 'Livres et culture', 'de': 'Bücher und Kultur'},
  'Mestieri': {'en': 'Jobs and trades', 'es': 'Oficios', 'pt': 'Profissões', 'fr': 'Métiers', 'de': 'Berufe'},
  'Mezzi di trasporto': {'en': 'Means of transport', 'es': 'Medios de transporte', 'pt': 'Meios de transporte', 'fr': 'Moyens de transport', 'de': 'Verkehrsmittel'},
  'Mobili e stanze': {'en': 'Furniture and rooms', 'es': 'Muebles y habitaciones', 'pt': 'Móveis e cômodos', 'fr': 'Meubles et pièces', 'de': 'Möbel und Räume'},
  'Montagna e neve': {'en': 'Mountains and snow', 'es': 'Montaña y nieve', 'pt': 'Montanha e neve', 'fr': 'Montagne et neige', 'de': 'Berge und Schnee'},
  'Musica e strumenti': {'en': 'Music and instruments', 'es': 'Música e instrumentos', 'pt': 'Música e instrumentos', 'fr': 'Musique et instruments', 'de': 'Musik und Instrumente'},
  'Oggetti di tutti i giorni': {'en': 'Everyday objects', 'es': 'Objetos de todos los días', 'pt': 'Objetos do dia a dia', 'fr': 'Objets du quotidien', 'de': 'Alltagsgegenstände'},
  'Paesi e terre del mondo': {'en': 'Countries and lands of the world', 'es': 'Países y tierras del mundo', 'pt': 'Países e terras do mundo', 'fr': 'Pays et terres du monde', 'de': 'Länder der Welt'},
  'Piccole creature': {'en': 'Little creatures', 'es': 'Pequeñas criaturas', 'pt': 'Pequenas criaturas', 'fr': 'Petites créatures', 'de': 'Kleine Geschöpfe'},
  "Sapori di mare e d'estate": {'en': 'Tastes of the sea and summer', 'es': 'Sabores del mar y del verano', 'pt': 'Sabores do mar e do verão', 'fr': 'Saveurs de la mer et de l’été', 'de': 'Geschmack von Meer und Sommer'},
  'Savana e foreste': {'en': 'Savannah and forests', 'es': 'Sabana y selvas', 'pt': 'Savana e florestas', 'fr': 'Savane et forêts', 'de': 'Savanne und Wälder'},
  'Sport': {'en': 'Sport', 'es': 'Deporte', 'pt': 'Esporte', 'fr': 'Sport', 'de': 'Sport'},
  'Tecnologia di casa': {'en': 'Home technology', 'es': 'Tecnología de casa', 'pt': 'Tecnologia de casa', 'fr': 'Technologie de la maison', 'de': 'Technik im Haus'},
  'Verdure e cucina': {'en': 'Vegetables and cooking', 'es': 'Verduras y cocina', 'pt': 'Legumes e cozinha', 'fr': 'Légumes et cuisine', 'de': 'Gemüse und Küche'},
  'Viaggi e grandi distanze': {'en': 'Travel and long distances', 'es': 'Viajes y grandes distancias', 'pt': 'Viagens e grandes distâncias', 'fr': 'Voyages et longues distances', 'de': 'Reisen und weite Wege'},
  'Volare in alto': {'en': 'Flying high', 'es': 'Volar alto', 'pt': 'Voar alto', 'fr': 'Voler haut', 'de': 'Hoch hinaus'},
  'Vulcani, vette e pianeti': {'en': 'Volcanoes, peaks and planets', 'es': 'Volcanes, cumbres y planetas', 'pt': 'Vulcões, picos e planetas', 'fr': 'Volcans, sommets et planètes', 'de': 'Vulkane, Gipfel und Planeten'},
};
