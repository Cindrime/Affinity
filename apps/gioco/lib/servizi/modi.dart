import 'catena_giorno.dart';
import 'dati.dart';
import 'lingua.dart';
import 'listino.dart';

/// La previsione resta separata dalla ricevuta anche se il tetto del
/// giorno riduce il premio. Una risposta assente non equivale a zero.
class PremioModo {
  final int previsto;
  final int? confermato;

  const PremioModo(this.previsto, this.confermato);

  static Future<PremioModo> riscuoti(Gioco g, String voce, int base, {String? rif}) async {
    final previsto = Listino.premio(voce, base);
    final confermato = await g.progressi.riscuotiPremio(voce, base,
        rif: rif, saldoServer: g.account.registrato && g.account.economiaAttiva);
    return PremioModo(previsto, confermato);
  }

  String testo({String suffisso = ''}) {
    if (confermato == 0) return tr('Nessuna moneta accreditata');
    final importo = confermato ?? previsto;
    final premio = tr('+{punti} monete{testo}', {
      'punti': importo,
      'testo': importo == previsto ? suffisso : '',
    });
    return confermato == null ? "${tr('Stima')} · $premio" : premio;
  }

  /// Per gli avvisi che contengono già il contesto della ricompensa.
  String avviso(String Function(int) frase) {
    final n = confermato;
    return n == null ? "${tr('Stima')} · ${frase(previsto)}" : frase(n);
  }
}

/// Dati delle modalità migliorate (dicembre 2026), salvati in [Progressi.modi]
/// insieme al resto dei progressi (telefono + account). Nessuno di questi dati
/// finisce nel profilo pubblico: il server legge solo i campi che espone.
class Modi {
  final Progressi p;
  Modi(this.p);

  Map<String, dynamic> _sezione(String k) {
    final x = p.modi[k];
    if (x is Map<String, dynamic>) return x;
    final nuova = x is Map ? Map<String, dynamic>.from(x) : <String, dynamic>{};
    p.modi[k] = nuova;
    return nuova;
  }

  static String oggi() => Progressi.giorno(DateTime.now());

  // ------------------------------------------------------------ Allenamento

  /// Statistiche dell'allenamento per tema: partite, trovate, indizi usati e la
  /// percentuale di trovate nel tema prima del primo allenamento (per vedere il miglioramento).
  Map<String, StatAllenamento> get allenamenti {
    final a = _sezione('allenamento');
    return {
      for (final e in a.entries)
        if (e.value is Map) e.key: StatAllenamento.daJson(Map<String, dynamic>.from(e.value as Map)),
    };
  }

  /// Registra una partita di allenamento sul [tema].
  Future<void> registraAllenamento(String tema, {required bool trovata, required int indizi}) async {
    final a = _sezione('allenamento');
    final prima = a[tema] is Map ? StatAllenamento.daJson(Map<String, dynamic>.from(a[tema] as Map)) : null;
    final base = prima?.inizio ?? _percentualeTema(tema);
    final s = StatAllenamento(
      partite: (prima?.partite ?? 0) + 1,
      trovate: (prima?.trovate ?? 0) + (trovata ? 1 : 0),
      indizi: (prima?.indizi ?? 0) + indizi,
      inizio: base,
      ultimo: oggi(),
    );
    a[tema] = s.toJson();
    await p.salva();
  }

  /// Percentuale di enigmi trovati nel tema nelle partite normali (null se ne hai giocate meno di 2).
  int? _percentualeTema(String tema) {
    final x = p.perTema[tema];
    if (x == null || x[0] < 2) return null;
    return (100 * x[1] / x[0]).round();
  }

  // ------------------------------------------------------------ Lampo

  int get recordLampo => (_sezione('lampo')['record'] as num? ?? 0).toInt();
  int get sessioniLampo => (_sezione('lampo')['sessioni'] as num? ?? 0).toInt();

  /// Salva una sessione Lampo finita; true se è il nuovo record.
  Future<bool> fineSessioneLampo(int punti) async {
    final l = _sezione('lampo');
    final record = punti > recordLampo;
    l['sessioni'] = sessioniLampo + 1;
    if (record) l['record'] = punti;
    await p.salva();
    return record;
  }

  // ------------------------------------------------------------ Avventura

  /// Salviamo solo i dieci id di ogni percorso, mai le risposte tradotte.
  Map<String, List<String>> get tracciati {
    final dati = _sezione('avventura')['tracciati'];
    if (dati is! Map) return {};
    return {
      for (final e in dati.entries)
        if (e.key is String && e.value is List && e.value.length == 10 &&
            (e.value as List).whereType<String>().toSet().length == 10)
          e.key as String: List<String>.from(e.value as List),
    };
  }

  Set<String> get mondiAperti {
    final dati = _sezione('avventura')['aperti'];
    return dati is List ? dati.whereType<String>().toSet() : <String>{};
  }

  /// Restituisce true solo quando ci sono nuovi mondi da salvare, anche
  /// alla prima apertura con un vecchio profilo che aveva soltanto le stelle.
  bool ricordaMondi(Map<String, List<String>> tappe, Set<String> aperti) {
    final noti = tracciati, sbloccati = mondiAperti;
    if (tappe.keys.every(noti.containsKey) && sbloccati.containsAll(aperti)) return false;
    final a = _sezione('avventura');
    a['tracciati'] = {...noti, ...tappe};
    a['aperti'] = {...sbloccati, ...aperti}.toList();
    return true;
  }

  Set<String> get forzieriAperti => {for (final x in _sezione('avventura')['forzieri'] as List? ?? const []) x.toString()};

  Future<void> apriForziere(String tema) async {
    final a = _sezione('avventura');
    a['forzieri'] = {...forzieriAperti, tema}.toList();
    await p.salva();
  }

  /// Stelle del livello boss di un mondo (0 = non ancora battuto).
  int stelleBoss(String tema) => ((_sezione('avventura')['boss'] as Map? ?? const {})[tema] as num? ?? 0).toInt();

  Future<void> salvaBoss(String tema, int stelle) async {
    final a = _sezione('avventura');
    final b = Map<String, dynamic>.from(a['boss'] as Map? ?? const {});
    if (stelle <= stelleBoss(tema)) return;
    b[tema] = stelle;
    a['boss'] = b;
    await p.salva();
  }

  // ------------------------------------------------------------ Classica

  int get serieClassica => (_sezione('classica')['serie'] as num? ?? 0).toInt();
  int get recordClassica => (_sezione('classica')['record'] as num? ?? 0).toInt();
  static const bonusSerieClassica = 25, ogniSerieClassica = 5;

  // Stesse soglie del servizio Eco, voce classica-serie. Anche da ospite
  // si può riscuotere una singola volta per giorno e per lunghezza della serie.
  static const _tettoSerie = 100;

  Map<String, int> _bonusDelGiorno(String data) {
    final c = _sezione('classica'), pagati = c['bonus'];
    if (c['giornoBonus'] != data || pagati is! Map) return {};
    return {
      for (final e in pagati.entries)
        if (e.key is String && e.value is int && e.value > 0) e.key as String: e.value as int,
    };
  }

  int _importoDisponibile(Map<String, int> pagati) {
    final residuo = _tettoSerie - pagati.values.fold<int>(0, (a, b) => a + b);
    if (residuo <= 0) return 0;
    return Listino.premio('classica-serie', bonusSerieClassica).clamp(0, residuo).toInt();
  }

  int? get prossimaSogliaClassica {
    final pagati = _bonusDelGiorno(oggi());
    if (_importoDisponibile(pagati) == 0) return null;
    var prossima = (serieClassica ~/ ogniSerieClassica + 1) * ogniSerieClassica;
    while (pagati.containsKey('$prossima')) {
      prossima += ogniSerieClassica;
    }
    return prossima;
  }

  /// Il bonus della serie è separato dagli XP e dalle monete della prima
  /// soluzione. Se il server non conferma l'importo, non lo annunciamo.
  Future<(int, int)> registraClassica(bool trovata, {bool saldoServer = false}) async {
    final c = _sezione('classica');
    final serie = trovata ? serieClassica + 1 : 0;
    c['serie'] = serie;
    if (serie > recordClassica) c['record'] = serie;
    if (serie > 0 && serie % ogniSerieClassica == 0) {
      final data = oggi(), chiave = '$serie';
      final pagati = _bonusDelGiorno(data);
      final importo = _importoDisponibile(pagati);
      if (importo > 0 && !pagati.containsKey(chiave)) {
        // Riserva anche le soglie in attesa di conferma. Un nuovo invio
        // dopo una disconnessione spetta alla coda, con lo stesso ID.
        c['giornoBonus'] = data;
        c['bonus'] = {...pagati, chiave: importo};
        final bonus = await p.riscuotiSerieClassica(importo, '$data-$serie', saldoServer: saldoServer);
        return (serie, bonus ?? 0);
      }
    }
    await p.salva();
    return (serie, 0);
  }

  // ------------------------------------------------------------ Categorie e Raccolta

  /// Sottocategorie completate («Geografia|Fiumi»), con la medaglia già data.
  Set<String> get medaglieCategorie => {for (final x in _sezione('categorie')['medaglie'] as List? ?? const []) x.toString()};

  Future<bool> segnaMedaglia(String chiave) async {
    if (medaglieCategorie.contains(chiave)) return false;
    _sezione('categorie')['medaglie'] = [...medaglieCategorie, chiave];
    await p.salva();
    return true;
  }

  /// Costellazioni (temi) completate: danno il titolo «Custode · tema».
  List<String> get costellazioniComplete => [for (final x in _sezione('raccolta')['complete'] as List? ?? const []) x.toString()];

  Future<bool> segnaCostellazione(String tema) async {
    if (costellazioniComplete.contains(tema)) return false;
    _sezione('raccolta')['complete'] = [...costellazioniComplete, tema];
    await p.salva();
    return true;
  }

  static String titoloCostellazione(String tema) => tr('Custode · {tema}', {'tema': tema});

  // ------------------------------------------------------------ Catena del giorno

  // Un vecchio risultato senza ID non documenta la parola di partenza.
  // Non trasferirne i punti alla sfida sincronizzata con gli amici.
  int puntiCatena(CatenaGiorno sfida) {
    final c = _sezione('catenaSfida');
    return sfida.corrisponde(c) ? (c['punti'] as num? ?? 0).toInt() : 0;
  }

  Future<bool> salvaCatena(CatenaGiorno sfida, int punti) async {
    if (punti <= puntiCatena(sfida)) return false;
    p.modi['catenaSfida'] = {...sfida.toJson(), 'punti': punti};
    await p.salva();
    return true;
  }

  // ------------------------------------------------------------ Infinito

  List<String> get temiInfinito => [for (final x in _sezione('infinito')['recenti'] as List? ?? const []) x.toString()];

  /// Monete già prese oggi in Infinito.
  int get premiInfinitoOggi {
    final i = _sezione('infinito');
    return i['giorno'] == oggi() ? (i['monete'] as num? ?? 0).toInt() : 0;
  }

  static const premioInfinito = 5, tettoInfinito = 50;

  Future<void> ricordaTemaInfinito(String tema) async {
    final i = _sezione('infinito');
    final t = tema.trim();
    i['recenti'] = [t, ...temiInfinito.where((x) => x.toLowerCase() != t.toLowerCase())].take(6).toList();
    await p.salva();
  }

  /// Premio per una parola trovata in Infinito, entro il tetto del giorno. Restituisce le monete date.
  Future<int> premiaInfinito({bool saldoServer = false}) async {
    final gia = premiInfinitoOggi;
    if (gia >= tettoInfinito) return 0;
    final n = premioInfinito.clamp(0, tettoInfinito - gia);
    final i = _sezione('infinito');
    final giorno = oggi();
    if (!saldoServer) {
      // Riserva subito la quota locale in caso di due chiusure ravvicinate.
      i['giorno'] = giorno;
      i['monete'] = gia + n;
      await p.guadagna('infinito', n);
      return n;
    }
    final pagato = await p.riscuotiPremio('infinito', n, saldoServer: true);
    if (pagato == null || pagato <= 0 || !identical(p.modi['infinito'], i)) return 0;
    // Il tetto è condiviso fra dispositivi. Conta solo le monete ricevute
    // su questo profilo, senza portare al nuovo giorno un bonus di ieri.
    if (giorno == oggi()) {
      final prima = premiInfinitoOggi;
      i['giorno'] = giorno;
      i['monete'] = prima + pagato;
      await p.salva();
    }
    return pagato;
  }
}

/// Minigioco del giorno: cambia ogni giorno e dà monete doppie.
class MinigiocoDelGiorno {
  static const giochi = ['filo', 'catena', 'intruso', 'ponte', 'ordina', 'svela'];
  static Map<String, String> get nomi => {'filo': tr('Filo'), 'catena': tr('Catena'), 'intruso': tr('Intruso'), 'ponte': tr('Ponte'), 'ordina': tr('Ordina'), 'svela': tr('Svela')};

  static String di(DateTime giorno) {
    final n = DateTime.utc(giorno.year, giorno.month, giorno.day).difference(DateTime.utc(2026, 1, 1)).inDays;
    return giochi[n % giochi.length];
  }

  static String get oggi => di(DateTime.now());
  static String get nomeOggi => nomi[oggi]!;
  static bool e(String gioco) => gioco == oggi;

  /// Moltiplicatore delle monete per [gioco] oggi.
  static int moltiplicatore(String gioco) => e(gioco) ? 2 : 1;
}

class StatAllenamento {
  final int partite, trovate, indizi;
  final int? inizio;
  final String? ultimo;
  const StatAllenamento({required this.partite, required this.trovate, required this.indizi, this.inizio, this.ultimo});

  factory StatAllenamento.daJson(Map<String, dynamic> j) => StatAllenamento(
        partite: (j['p'] as num? ?? 0).toInt(),
        trovate: (j['t'] as num? ?? 0).toInt(),
        indizi: (j['i'] as num? ?? 0).toInt(),
        inizio: (j['inizio'] as num?)?.toInt(),
        ultimo: j['ultimo'] as String?,
      );

  Map<String, dynamic> toJson() => {'p': partite, 't': trovate, 'i': indizi, if (inizio != null) 'inizio': inizio, if (ultimo != null) 'ultimo': ultimo};

  int get percentuale => partite == 0 ? 0 : (100 * trovate / partite).round();
  double get mediaIndizi => partite == 0 ? 0 : indizi / partite;
}
