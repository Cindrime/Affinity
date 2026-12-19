import 'package:motore_gioco/motore_gioco.dart'
    show senzaAccenti, normalizza, riempiSegnaposto;

part 'traduzioni_testimone.dart';

List<Verbale> verbaliPer(String lingua) => _edizioni[lingua] ?? verbali;

String testoVerbali(String lingua, String chiave,
        [Map<String, Object?> valori = const {}]) =>
    riempiSegnaposto(_dizionario[chiave]?[lingua] ?? chiave, valori);

/// Fascicoli confezionati con l'app. Le tre descrizioni dell'oggetto
/// consentono di trovarne il nome. Le altre due deposizioni sono incompatibili:
/// il documento d'archivio, mostrato solo dopo, stabilisce quale sia falsa.
class Verbale {
  final String id, titolo, scena, parola, documento, prova, mente, spiegazione;
  final List<(String, String)> voci;
  final List<String> varianti;

  // Il trattino del francese «cerf-volant» non è sulla tastiera del gioco.
  int get lettere => normalizza(parola).replaceAll(' ', '').length;

  bool accetta(String ipotesi) {
    final risposta = senzaAccenti(normalizza(ipotesi));
    return [parola, ...varianti]
        .any((p) => senzaAccenti(normalizza(p)) == risposta);
  }

  const Verbale({
    required this.id,
    required this.titolo,
    required this.scena,
    required this.parola,
    required this.voci,
    required this.documento,
    required this.prova,
    required this.mente,
    required this.spiegazione,
    this.varianti = const [],
  });
}

const verbali = [
  Verbale(
    id: 'rotta',
    titolo: 'La rotta spezzata',
    scena:
        'L’ammiraglio scopre una teca vuota nella sala delle carte nautiche. Quale strumento è scomparso?',
    parola: 'bussola',
    voci: [
      ('Nora', 'Sotto il vetro si vedeva una rosa dei venti.'),
      ('Lino', 'Alle 22 la teca era già vuota.'),
      ('Enea', 'Anche girandolo, l’ago tornava sempre a nord.'),
      ('Ada', 'Alle 22 lo strumento era ancora nella teca.'),
      ('Milo', 'Lo usavamo per orientarci anche senza stelle.'),
    ],
    documento: 'La fotografia',
    prova:
        'Nella foto la bussola è nella teca. L’orologio sullo sfondo segna le 21.55 e, come ogni sera, è indietro di cinque minuti.',
    mente: 'Lino',
    spiegazione:
        'Quando è scattata la foto erano le 22 esatte. La bussola era ancora lì, proprio come ricorda Ada. Lino anticipa la sparizione.',
  ),
  Verbale(
    id: 'sipario',
    titolo: 'L’ultimo applauso',
    scena:
        'Al teatro di vetro hanno sostituito il segnatempo del prestigiatore. Qual era il pezzo originale?',
    parola: 'clessidra',
    voci: [
      ('Vera', 'Per ricominciare il numero la giravamo sottosopra.'),
      ('Ciro', 'Due bulbi di vetro si univano in una strozzatura.'),
      ('Tea', 'La sabbia originale era rossa.'),
      ('Aldo', 'L’ultimo granello cadeva dopo tre minuti esatti.'),
      ('Iris', 'La sabbia originale era blu.'),
    ],
    documento: 'La nota di scena',
    prova:
        'La prima sarta scrisse che la sabbia originale era tinta come il sipario. Nello stesso registro trovi un campione di quel velluto, color cremisi.',
    mente: 'Iris',
    spiegazione:
        'Il cremisi è una tonalità di rosso. Tea descrive l’originale. La sabbia blu di cui parla Iris non può essere quella del prestigiatore.',
  ),
  Verbale(
    id: 'concerto',
    titolo: 'Il concerto clandestino',
    scena:
        'Due ponti attraversano il canale. A mezzanotte, sotto uno dei due, qualcuno ha suonato un breve assolo. Con quale strumento?',
    parola: 'violino',
    voci: [
      ('Livio', 'La musica veniva dal ponte delle Rose.'),
      ('Rina', 'L’esecutrice lo teneva fra spalla e mento.'),
      ('Omar', 'Ho visto l’archetto passare sulle corde.'),
      ('Vito', 'La musica veniva dal ponte della Luna.'),
      ('Gina', 'Le quattro corde erano accordate in sol, re, la e mi.'),
    ],
    documento: 'Il registro dei ponti',
    prova:
        'La violinista ha suonato al riparo sotto un arco di pietra. Il ponte delle Rose è interamente in legno. Quello della Luna ha tre archi di granito.',
    mente: 'Livio',
    spiegazione:
        'Soltanto il ponte della Luna ha archi di pietra. Vito dice la verità. Livio indica il ponte sbagliato.',
  ),
  Verbale(
    id: 'cornice',
    titolo: 'La cornice vuota',
    scena:
        'Il restauratore ha sigillato due casse, A e B, poi è scomparso. In una c’è il pezzo originale della cornice dorata. Che cosa incorniciava?',
    parola: 'specchio',
    voci: [
      ('Eva', 'Chi gli sta di fronte vi vede il proprio volto.'),
      ('Leo', 'Il pezzo originale è nella cassa B.'),
      ('Nina', 'Sul retro del vetro c’è uno strato d’argento.'),
      ('Olga', 'Il pezzo originale è nella cassa A.'),
      ('Renzo', 'Le scritte che riflette si leggono al contrario.'),
    ],
    documento: 'La distinta di carico',
    prova:
        'Lo specchio pesa 8 kg. Le due casse vuote pesano 3 kg ciascuna. Dopo la chiusura, la cassa A pesa 7 kg e la B ne pesa 11.',
    mente: 'Olga',
    spiegazione:
        'Tolti i 3 kg della cassa, in A restano 4 kg e in B esattamente 8. Solo la B può contenere lo specchio. Leo dice la verità.',
  ),
  Verbale(
    id: 'vento',
    titolo: 'Il messaggio del vento',
    scena:
        'A mezzogiorno un segnale si è alzato da uno dei due tetti della cittadella. Quale giocattolo hanno usato per inviarlo?',
    parola: 'aquilone',
    voci: [
      ('Alba', 'Era un rombo di carta con una lunga coda.'),
      ('Dino', 'Il vento lo teneva in volo.'),
      ('Ivo', 'Il filo partiva dal tetto dell’archivio.'),
      ('Rosa', 'Una bambina srotolava lo spago da un rocchetto.'),
      ('Noè', 'Il filo partiva dal tetto della biblioteca.'),
    ],
    documento: 'La pianta dei tetti',
    prova:
        'Il rocchetto era fissato alla ringhiera del tetto a est della torre. Sulla pianta il nord è in basso. L’archivio è a destra della torre, la biblioteca a sinistra.',
    mente: 'Ivo',
    spiegazione:
        'Ruota la pianta di mezzo giro per riportare il nord in alto. A est, sulla destra, ora trovi la biblioteca. Noè aveva visto bene.',
  ),
];
