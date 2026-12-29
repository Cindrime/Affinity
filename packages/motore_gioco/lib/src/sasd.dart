import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'enigma.dart';
import 'testo.dart';
import 'percentuali.dart';
import 'mira.dart';

/// Risultato del calcolo dell'affinità per un tentativo.
class Affinita {
  /// Percentuale da 0 a 100 con due decimali. Null se la parola non è conosciuta.
  final double? percentuale;

  /// La parola dopo la correzione silenziosa dei refusi.
  final String parola;

  /// Vero se è la risposta (anche come plurale, forma flessa o sinonimo rigoroso).
  final bool esatta;
  final bool datiMancanti;
  final String? motivo, legame;

  /// Se la parola è stata corretta, quella scritta davvero (per mostrare «bicchere → bicchiere»).
  final String? correttaDa;

  /// Parola sconosciuta: fino a 3 parole vere vicine per «Forse intendevi…?» (mai la soluzione).
  final List<String> suggerimenti;

  const Affinita(this.percentuale, this.parola, {this.esatta = false, this.correttaDa, this.datiMancanti = false, this.motivo, this.legame, this.suggerimenti = const []});
}

/// Cosa voleva scrivere il giocatore, prima di calcolare la percentuale (vedi [Sasd.riconosci]).
class Riconosciuta {
  /// La parola da valutare (corretta se serviva); null se non si capisce.
  final String? parola;
  final bool esatta;

  /// Vero se la parola vale per un'equivalenza approvata dall'admin.
  final bool equivalenza;

  /// La parola scritta davvero, se è stata corretta.
  final String? correttaDa;
  final List<String> suggerimenti;

  /// Parola che il gioco non aveva e che il server conosce: la parola del gioco che le somiglia di più ('' = nessuna).
  final String? somiglia;
  const Riconosciuta(this.parola, {this.somiglia, this.esatta = false, this.equivalenza = false, this.correttaDa, this.suggerimenti = const []});
}

/// SASD (Sistema di Affinità Semantica Dinamica), versione leggera per il telefono.
///
/// Per gli enigmi legge i punteggi prodotti sul server. I vettori locali
/// rimangono disponibili per parole ponte e ricerca dei minigiochi.
class Sasd {
  /// Dimensione dei vettori: 300 per i vecchi dati italiani (fino all'8/12/2026), 150 per i vettori fastText
  /// addestrati da noi (dicembre 2026). Si ricava dalla grandezza di vettori.bin.
  final int dim;
  static const _ancore = [
    [0.0, 0.0], [20.0, 12.0], [40.0, 32.0], [60.0, 60.0], [80.0, 86.0], [90.0, 96.0], [100.0, 99.9]
  ];
  static const _pavimento = 6.0;

  final Map<String, int> _indice;
  final Int8List _vettori;
  final Float32List _norme;
  /// L'archivio delle percentuali in uso. Si può sostituire con quello scaricato dal server
  /// (vedi [cambiaPercentuali]); le partite in corso usano il nuovo dal tentativo dopo.
  Percentuali? percentuali;
  /// Punteggi di Mira per la lingua di questo motore (uguali in tutte le lingue), scaricati dal server.
  /// null = motore di base com'era (interruttore spento o non ancora scaricati).
  PunteggiMira? mira;
  final Map<String, Set<String>> _plurali;
  final Map<String, List<String>> _sinonimi;

  Sasd._(this.dim, this._indice, this._vettori, this._norme, this.percentuali, this._plurali, this._sinonimi);

  int get parole => _indice.length;

  /// Mette in uso un altro archivio delle percentuali (di solito quello aggiornato dal server).
  /// Solo se è per lo stesso vocabolario (stessa firma) e sano; altrimenti resta quello di prima
  /// e torna false.
  bool cambiaPercentuali(Uint8List archivio, [Uint8List? motivi]) {
    final attuale = percentuali;
    if (attuale == null) return false;
    try {
      final nuovo = Percentuali(archivio, attuale.parole - attuale.extra.length, motivi);
      if (nuovo.firma != attuale.firma || !nuovo.sano) return false;
      percentuali = nuovo;
      return true;
    } catch (_) {
      return false;
    }
  }
  int? _indicePercentuale(String parola) => _indice[parola] ?? percentuali?.extra[parola];
  bool conosce(String parola) => forma(parola) != null;

  // ---- parole composte (29/12/2026, Andrei: «permettere gli spazi, in futuro molte più parole composte»)
  /// Composti di questa lingua, dall'elenco del server (GET /api/composti/<lingua>): forma piana → grafia vera.
  final Map<String, String> _composti = {};

  /// Un pezzo del composto è la soluzione stessa («luna di miele» per «luna»): molto vicino, mai 100. Come eco/composti.js.
  static const pezzoSoluzione = 80.0;

  /// Mette in uso l'elenco dei composti (vuoto = interruttore «Parole composte» spento).
  void impostaComposti(Iterable<String> voci) {
    _composti.clear();
    for (final v in voci) {
      final k = piana(v);
      if (k.isNotEmpty && !_indice.containsKey(k)) _composti[k] = v;
    }
    _perLunghezza = null;
  }

  int get composti => _composti.length;

  /// La lingua di questo motore, per le particelle («to whisper» = «whisper»).
  String lingua = 'it';

  /// Come il gioco chiama la parola scritta, se la conosce: «liberoprofessionista» e «libero-professionista» →
  /// «libero professionista», «porta foglio» → «portafoglio». Null se non la conosce (non corregge i refusi).
  String? forma(String parola) {
    final s = normalizza(parola);
    if (_indicePercentuale(s) != null || _equivalenze.containsKey(senzaAccenti(s))) return s;
    return mira?.chiaveNuova(s) ?? _composta(s) ?? _dalServer[piana(s)]?.$1 ?? _verbale(s, lingua) ?? _verbale(senzaParticella(s, lingua), lingua);
  }

  /// «give up» così com'è, se il gioco conosce «give».
  String? _verbale(String scritta, String l) {
    final v = verboConParticella(scritta, l);
    return v != null && _indicePercentuale(v) != null ? scritta : null;
  }

  String? _composta(String scritta) {
    final c = _composti[piana(scritta)];
    if (c != null) return c;
    final solo = senzaParticella(scritta, lingua);
    if (solo != normalizza(scritta)) {
      final f = _indicePercentuale(solo) != null ? solo : mira?.chiaveNuova(solo) ?? _composti[piana(solo)];
      if (f != null) return f;
    }
    final unita = scritta.replaceAll(_segni, '');
    return unita != scritta && _indicePercentuale(unita) != null ? unita : null;
  }

  static final _segni = RegExp(r"[\s']");

  // ---- tutte le parole (29/12/2026, Andrei: «voglio tutte le parole del mondo nel server»)
  /// Parole che il telefono non ha e che il server conosce (GET /api/parola/<lingua>/<parola>, eco/tutte_parole.js):
  /// forma piana → (grafia, parola del gioco che le somiglia di più; '' = nessun legame, vale 0%).
  final Map<String, (String, String)> _dalServer = {};

  /// Aggiunge una parola conosciuta dal server. Con [sospetta] (forse un errore di battitura) vince la correzione, se è sicura.
  void aggiungiDalServer(String parola, String somiglia, {bool sospetta = false}) {
    final k = piana(parola), eq = normalizza(somiglia);
    if (k.isEmpty || _indice.containsKey(k) || (eq.isNotEmpty && _indicePercentuale(eq) == null)) return;
    if (sospetta && correzioneSicura(parola) != null) return;
    if (_dalServer.length > 2000) _dalServer.remove(_dalServer.keys.first);
    _dalServer[k] = (normalizza(parola), eq);
  }

  /// La parola del gioco con cui confrontare [parola], se questa viene dal server.
  String? somiglia(String parola) => _indicePercentuale(normalizza(parola)) != null ? null : _dalServer[piana(parola)]?.$2;

  /// Vero se il telefono da solo non conosce [t] (o la cambierebbe in un'altra parola): conviene chiedere al server.
  bool daCercare(String t, [Enigma? e]) {
    final n = piana(t).length;
    return n >= 3 && n <= 40 && forma(t) == null && !(e != null && riconosci(e, t).esatta);
  }

  /// Parole che il gioco non aveva e che l'admin ha fatto valere come una parola conosciuta (da /api/parole-extra).
  final Map<String, String> _equivalenze = {};

  /// Imposta le equivalenze approvate: valgono solo per parole sconosciute verso parole conosciute.
  void impostaEquivalenze(Map<String, String> m) {
    _equivalenze.clear();
    m.forEach((da, a) {
      final k = senzaAccenti(normalizza(da)), v = normalizza(a);
      if (k.isNotEmpty && !_indice.containsKey(k) && _indice.containsKey(v)) _equivalenze[k] = v;
    });
  }

  /// Costruisce il SASD dai file preparati (vocabolario, vettori, relazioni, plurali, sinonimi).
  factory Sasd.daDati({
    required String vocabolario,
    required Uint8List vettori,
    Uint8List? archivioPercentuali,
    Uint8List? motiviAffinita,
    String plurali = '[]',
    String sinonimi = '{}',
  }) {
    final parole = vocabolario.split('\n');
    final indice = <String, int>{for (var i = 0; i < parole.length; i++) parole[i]: i};
    final dim = vettori.lengthInBytes ~/ parole.length;
    final v = Int8List.view(vettori.buffer, vettori.offsetInBytes, parole.length * dim);
    final norme = Float32List(parole.length);
    for (var i = 0; i < parole.length; i++) {
      var s = 0;
      final o = i * dim;
      for (var k = 0; k < dim; k++) {
        s += v[o + k] * v[o + k];
      }
      norme[i] = math.sqrt(s.toDouble());
    }
    bool parola(Object? x) => x is String && x.trim().isNotEmpty;
    final coppie = jsonDecode(plurali);
    if (coppie is! List) throw const FormatException('Formato plurali.json non valido');
    final pl = <String, Set<String>>{};
    for (final c in coppie) {
      if (c is! List || c.length != 2 || !c.every(parola)) {
        throw const FormatException('Coppia non valida in plurali.json');
      }
      final a = c[0] as String, b = c[1] as String;
      pl.putIfAbsent(a, () => {}).add(b);
      pl.putIfAbsent(b, () => {}).add(a);
    }
    final gruppi = jsonDecode(sinonimi);
    if (gruppi is! Map<String, dynamic>) throw const FormatException('Formato sinonimi.json non valido');
    final sin = <String, List<String>>{};
    for (final e in gruppi.entries) {
      final v = e.value;
      if (!parola(e.key) || v is! List || v.isEmpty || !v.every(parola)) {
        throw const FormatException('Gruppo non valido in sinonimi.json');
      }
      sin[e.key] = List<String>.from(v);
    }
    return Sasd._(dim, indice, v, norme, archivioPercentuali == null ? null : Percentuali(archivioPercentuali, parole.length, motiviAffinita), pl, sin);
  }

  /// Vicinanza tra due parole (0..1), null se una delle due non è conosciuta.
  double? vicinanza(String a, String b) {
    final i = _indice[a], j = _indice[b];
    if (i == null || j == null) return null;
    final ni = _norme[i], nj = _norme[j];
    if (ni == 0 || nj == 0) return 0;
    var s = 0;
    final oi = i * dim, oj = j * dim;
    for (var k = 0; k < dim; k++) {
      s += _vettori[oi + k] * _vettori[oj + k];
    }
    return (s / (ni * nj)).clamp(0.0, 1.0);
  }

  static const _funzionali = {
    'della', 'delle', 'dello', 'degli', 'dalla', 'dalle', 'dallo', 'dagli', 'nella', 'nelle', 'nello', 'negli', 'sulla', 'sulle', 'sullo', 'sugli', 'alla', 'alle', 'allo', 'agli', 'anche', 'sono', 'come', 'questo', 'questa', 'questi', 'queste', 'quello', 'quella', 'quelli', 'quelle', 'essere', 'avere', 'fare', 'stato', 'stata', 'molto', 'molti', 'molte', 'tutto', 'tutti', 'tutte', 'quando', 'dove', 'perché', 'mentre', 'però', 'quindi', 'ogni', 'altro', 'altri', 'altra', 'altre', 'loro', 'suoi', 'sue', 'propri', 'proprio', 'propria', 'stesso', 'stessa', 'invece', 'ancora', 'sempre', 'dopo', 'prima', 'senza', 'verso', 'dentro', 'fuori', 'sotto', 'sopra', 'tipo', 'tipi', 'cosa', 'cose', 'modo', 'parte', 'esempio', 'genere', 'oggetto', 'oggetti', 'qualcosa', 'nessuno', 'ciascuno', 'alcuni', 'alcune', 'possono', 'viene', 'vengono', 'erano', 'aveva', 'hanno',
  };

  /// Una parola «ponte» tra il tentativo e la soluzione: tra le parole comuni del vocabolario,
  /// quella più vicina a entrambe (calcolata con i vettori del gioco, niente da inventare).
  /// Esclude le parole con la stessa radice di [a], di [b] o di quelle in [escludi]. Null se nessuna è abbastanza vicina.
  String? ponte(String a, String b, {Set<String> escludi = const {}, int comuni = 20000, double minimo = .38}) {
    final i = _indice[normalizza(a)], j = _indice[normalizza(b)];
    if (i == null || j == null) return null;
    final ni = _norme[i], nj = _norme[j];
    if (ni == 0 || nj == 0) return null;
    String radice(String x) => x.length <= 4 ? x : x.substring(0, x.length - 2 < 4 ? 4 : x.length - 2);
    final vietate = {radice(normalizza(a)), radice(normalizza(b)), for (final e in escludi) radice(normalizza(e))};
    final parole = _indice.keys.toList(growable: false);
    final oi = i * dim, oj = j * dim;
    String? migliore;
    var punteggio = minimo;
    final n = math.min(comuni, parole.length);
    final soloLettere = RegExp(r'^[a-zàèéìòùáíóúçâêîôûãõñäöüßëïœæ]{4,14}$');
    for (var w = 60; w < n; w++) {
      if (w == i || w == j) continue;
      final nw = _norme[w];
      if (nw == 0) continue;
      final ow = w * dim;
      var sa = 0, sb = 0;
      for (var k = 0; k < dim; k++) {
        final x = _vettori[ow + k];
        sa += x * _vettori[oi + k];
        sb += x * _vettori[oj + k];
      }
      final m = math.min(sa / (nw * ni), sb / (nw * nj));
      if (m <= punteggio) continue;
      final p = parole[w];
      if (!soloLettere.hasMatch(p) || _funzionali.contains(p) || vietate.any((r) => p.startsWith(r) || r.startsWith(radice(p)))) continue;
      punteggio = m;
      migliore = p;
    }
    return migliore;
  }

  /// Aiuto «direzione» (proposta F4): parole comuni del vocabolario «nella direzione giusta», cioè le più
  /// calde che il gioco valuta sotto [massimo] (e almeno [minimo]) di affinità con la soluzione, così
  /// orientano senza svelarla. Radici diverse tra loro e dalla soluzione (e da [escludi]), dalla più calda.
  /// Le percentuali sono quelle che il giocatore vedrebbe scrivendole. Vuoto se mancano i dati.
  List<(String, double)> direzione(Enigma e, {double minimo = 20, double massimo = 60, int quante = 2, int comuni = 20000, int esamina = 3000, Set<String> escludi = const {}}) {
    final t = _vettore(e.parola);
    if (t == null) return const [];
    String radice(String x) => x.length <= 4 ? x : x.substring(0, x.length - 2 < 4 ? 4 : x.length - 2);
    final vietate = {for (final f in {e.parola, ...e.forme, ...escludi}) for (final pezzo in normalizza(f).split(' ')) if (pezzo.length >= 3) radice(pezzo)};
    bool simile(String p, Iterable<String> radici) => radici.any((r) => p.startsWith(r) || r.startsWith(radice(p)));
    final parole = _indice.keys.toList(growable: false);
    final n = math.min(comuni, parole.length);
    final soloLettere = RegExp(r"^[a-zàèéìòùáíóúçâêîôûãõñäöüßëïœæ]{4,14}$");
    final candidate = <(double, String)>[];
    for (var w = 60; w < n; w++) {
      final p = parole[w];
      if (!soloLettere.hasMatch(p) || _funzionali.contains(p)) continue;
      final c = _coseno(t, w);
      if (c > 0) candidate.add((c, p));
    }
    candidate.sort((a, b) => b.$1.compareTo(a.$1));
    // le più vicine per i vettori, poi si tengono quelle che il gioco mette nella fascia giusta
    final buone = <(String, double)>[];
    for (final (_, p) in candidate.take(esamina)) {
      if (simile(p, vietate)) continue;
      final pct = valuta(e, p).percentuale;
      if (pct != null && pct >= minimo && pct <= massimo) buone.add((p, pct));
    }
    buone.sort((a, b) => b.$2.compareTo(a.$2));
    final scelte = <(String, double)>[];
    for (final b in buone) {
      if (scelte.length == quante) break;
      if (!simile(b.$1, [for (final s in scelte) radice(s.$1)])) scelte.add(b);
    }
    return scelte;
  }

  /// Modalità «al contrario»: dagli indizi (parole) del giocatore, le parole che il SASD pensa siano la risposta,
  /// dalla più probabile. Si cercano tra le parole comuni, escludendo gli indizi stessi e quelle in [escludi].
  List<String> indovina(List<String> indizi, {Set<String> escludi = const {}, int comuni = 20000, int quanti = 3}) {
    final idx = [for (final w in indizi) ...(_indice.containsKey(normalizza(w)) ? [normalizza(w)] : pezziComposto(w))]
        .map((w) => _indice[w]).whereType<int>().where((i) => _norme[i] > 0).toList();
    if (idx.isEmpty) return const [];
    String radice(String x) => x.length <= 4 ? x : x.substring(0, x.length - 2 < 4 ? 4 : x.length - 2);
    final vietate = {for (final w in [...indizi, ...escludi]) radice(normalizza(w))};
    final parole = _indice.keys.toList(growable: false);
    final n = math.min(comuni, parole.length);
    final soloLettere = RegExp(r'^[a-zàèéìòùáíóúçâêîôûãõñäöüßëïœæ]{3,14}$');
    final migliori = <(double, String)>[];
    for (var w = 60; w < n; w++) {
      final nw = _norme[w];
      if (nw == 0 || idx.contains(w)) continue;
      final ow = w * dim;
      var somma = 0.0, minimo = 1.0;
      for (final i in idx) {
        final oi = i * dim;
        var x = 0;
        for (var k = 0; k < dim; k++) {
          x += _vettori[ow + k] * _vettori[oi + k];
        }
        final c = x / (nw * _norme[i]);
        somma += c;
        if (c < minimo) minimo = c;
      }
      // media più un premio a chi è vicino a TUTTI gli indizi, non solo a uno
      final punteggio = somma / idx.length * .7 + minimo * .3;
      if (migliori.length == quanti && punteggio <= migliori.last.$1) continue;
      final p = parole[w];
      if (!soloLettere.hasMatch(p) || _funzionali.contains(p) || vietate.any((r) => p.startsWith(r) || r.startsWith(radice(p)))) continue;
      migliori.add((punteggio, p));
      migliori.sort((a, b) => b.$1.compareTo(a.$1));
      if (migliori.length > quanti) migliori.removeLast();
    }
    return [for (final m in migliori) m.$2];
  }

  /// Tutte le forme che valgono come risposta esatta.
  Set<String> formeEsatte(Enigma e) {
    final f = {e.parola, ...e.forme};
    // Il catalogo editoriale include le forme valide per lo specifico significato.
    // Es. Mosca è una città e «mosche» non è una sua forma plurale.
    if (percentuali?.idsEditoriali.contains(e.id) != true && !e.id.startsWith('aehtra-') && e.autore != 'aehtra') {
      f.addAll(_plurali[e.parola] ?? const {});
      f.addAll(_sinonimi[e.parola] ?? const []);
    }
    return {for (final x in f) normalizza(x)};
  }

  /// Parole del vocabolario divise per lunghezza (solo lettere), preparate alla prima correzione.
  /// Per ogni lunghezza: (parola, parola senza accenti, lettere presenti come bit).
  List<List<(String, String, int)>>? _perLunghezza;
  List<List<(String, String, int)>> get _gruppi {
    final g = _perLunghezza;
    if (g != null) return g;
    final out = List<List<(String, String, int)>>.generate(41, (_) => <(String, String, int)>[]);
    final soloLettere = RegExp(r'^[a-zàèéìòùáíóúçâêîôûãõñäöüßëïœæ]+$');
    for (final p in _indice.keys) {
      if (p.length < 2 || p.length > 40 || !soloLettere.hasMatch(p)) continue;
      final ps = senzaAccenti(p);
      out[ps.length.clamp(2, 40)].add((p, ps, _lettere(ps)));
    }
    for (final c in _composti.entries) {
      if (c.key.length > 2 && c.key.length <= 40) out[c.key.length].add((c.value, c.key, _lettere(c.key)));
    }
    return _perLunghezza = out;
  }

  /// Le lettere di una parola come bit (filtro veloce prima della distanza vera).
  static int _lettere(String s) {
    var m = 0;
    for (final c in s.codeUnits) {
      m |= 1 << ((c - 97) & 31);
    }
    return m;
  }

  static int _bit(int x) {
    var n = 0;
    while (x != 0) {
      x &= x - 1;
      n++;
    }
    return n;
  }

  /// Soglia della correzione automatica: mezzo errore fino a 5 lettere (solo tasto vicino, lettere
  /// invertite o doppia), un errore da 6 a 8 lettere, un errore e mezzo da 9 lettere in su.
  static double sogliaRefuso(int lettere) => lettere <= 5 ? .5 : lettere <= 8 ? 1.0 : 1.5;

  /// Parole vere vicine a una parola che non esiste, dalla più vicina (a pari distanza la più comune).
  /// Guarda il vocabolario e, se date, anche le [risposte] (soluzioni di più parole o fuori vocabolario).
  static const _dopoTutte = 1 << 30; // i composti, a pari distanza, vengono dopo le parole del vocabolario
  List<(String, double)> _vicine(String t, double limite, Iterable<String> risposte) {
    final out = <(String, double, int)>[];
    final viste = <String>{};
    final mt = _lettere(t);
    // ogni errore da mezzo punto cambia al massimo due lettere dell'insieme: le parole troppo diverse si saltano
    final maxDiverse = (limite * 4).floor();
    final dl = (limite * 2).floor();
    for (var len = math.max(2, t.length - dl); len <= math.min(40, t.length + dl); len++) {
      for (final (p, ps, mp) in _gruppi[len]) {
        if (_bit(mt ^ mp) > maxDiverse) continue;
        final d = distanzaTastiera(t, ps, limite: limite);
        if (d <= limite && viste.add(p)) out.add((p, d, _indice[p] ?? _dopoTutte));
      }
    }
    for (final r in risposte) {
      final rp = piana(r);
      if (rp.isEmpty || viste.contains(r)) continue;
      final d = distanzaTastiera(t, rp, limite: limite);
      if (d <= limite && viste.add(r)) out.add((r, d, -1));
    }
    out.sort((a, b) => a.$2 != b.$2 ? a.$2.compareTo(b.$2) : a.$3.compareTo(b.$3));
    return [for (final x in out) (x.$1, x.$2)];
  }

  /// Correzione automatica SICURA di una parola che non esiste (idea refusi 2, dicembre 2026):
  /// corregge solo se c'è UNA SOLA parola vera più vicina di tutte le altre, entro [sogliaRefuso].
  /// Restituisce null se non è sicura: allora resta «Non conosco» (con i suggerimenti).
  String? correzioneSicura(String scritta) {
    final t = piana(scritta), divisa = normalizza(scritta).contains(' ');
    if (t.length < 4 || t.length > 40 || _indice.containsKey(t)) return null;
    final v = [for (final x in _vicine(t, sogliaRefuso(t.length), const [])) if (!divisa || x.$1.contains(_segniComposto)) x];
    if (v.isEmpty) return null;
    final distinte = {for (final x in v) if (x.$2 == v.first.$2) senzaAccenti(x.$1)};
    return distinte.length == 1 ? v.first.$1 : null;
  }

  /// Riconosce cosa voleva scrivere il giocatore (errori di battitura, dicembre 2026), senza percentuali:
  ///  - la soluzione vale anche senza accenti, spazi o apostrofi («citta» = «città»), tranne quando la
  ///    parola scritta è un'altra parola vera e comune almeno la metà («papa» non è «papà»);
  ///  - una parola che non esiste viene corretta se la parola vera più vicina è una sola
  ///    (o se è la soluzione stessa a mezzo errore: un solo tasto sbagliato);
  ///  - altrimenti [Riconosciuta.parola] è null e [Riconosciuta.suggerimenti] propone fino a 3 parole
  ///    vicine per «Forse intendevi…?». La soluzione e le parole con la sua stessa radice non ci sono mai:
  ///    chi tira a indovinare non riceve aiuti.
  Riconosciuta riconosci(Enigma e, String tentativo) {
    final scritta = normalizza(tentativo);
    final esatte = formeEsatte(e);
    if (esatte.contains(scritta)) return Riconosciuta(scritta, esatta: true);
    final chiave = piana(scritta);
    final iScritta = _indicePercentuale(scritta);
    for (final x in esatte) {
      if (piana(x) != chiave) continue;
      // in italiano «papa» (parola vera, comune quanto «papà») resta una parola a sé; «citta», «perche»
      // (refusi dei giornali, molto più rari della forma accentata) valgono come la soluzione
      final ix = _indicePercentuale(x);
      if (percentuali == null || iScritta == null || ix == null || iScritta > ix * 2) {
        return Riconosciuta(x, esatta: true, correttaDa: _mostraCorrezione(x, scritta));
      }
    }
    if (iScritta != null && !esatte.any((x) => senzaParticella(x, e.lingua) != x && piana(senzaParticella(x, e.lingua)) == chiave)) return Riconosciuta(scritta);
    // «to whisper» per la soluzione «whisper», o il contrario
    final solo = senzaParticella(scritta, e.lingua), conParticella = solo != scritta;
    for (final x in esatte) {
      if (senzaParticella(x, e.lingua) != x && piana(senzaParticella(x, e.lingua)) == piana(solo)) {
        return Riconosciuta(x, esatta: true, correttaDa: scritta);
      }
    }
    final daSolo = conParticella ? riconosci(e, solo) : null;
    if (daSolo != null && daSolo.esatta && piana(daSolo.parola!) == piana(solo)) {
      return Riconosciuta(daSolo.parola, esatta: true, correttaDa: scritta);
    }
    final equivalente = _equivalenze[senzaAccenti(scritta)];
    // un'equivalenza dell'admin dà la percentuale di una parola conosciuta, mai la soluzione
    if (equivalente != null) return Riconosciuta(esatte.contains(equivalente) ? null : equivalente, equivalenza: true);
    // composto dell'elenco, comunque scritto; oppure parola del vocabolario scritta staccata («porta foglio»)
    final composta = _composta(scritta);
    if (composta != null) return Riconosciuta(composta, correttaDa: normalizza(composta) == scritta ? null : scritta);
    final server = _dalServer[chiave];
    if (server != null) return Riconosciuta(server.$1, somiglia: server.$2, correttaDa: server.$1 == scritta ? null : scritta);
    // «to whispr»: il refuso si cerca nella parola senza particella
    if (daSolo?.parola != null) return Riconosciuta(daSolo!.parola, esatta: daSolo.esatta, correttaDa: scritta, equivalenza: daSolo.equivalenza, somiglia: daSolo.somiglia);
    final verbale = _verbale(scritta, e.lingua);
    if (verbale != null) return Riconosciuta(verbale);
    final t = chiave;
    if (t.length < 4 || t.length > 40) return Riconosciuta(null);
    final soglia = sogliaRefuso(t.length);
    // chi scrive uno spazio vuole un composto (o la soluzione): «il mare» non diventa «limare»
    final divisa = scritta.contains(' ');
    final vicine = [
      for (final x in _vicine(t, soglia + .5, esatte.where((x) => !_indice.containsKey(x))))
        if (!divisa || x.$1.contains(_segniComposto) || esatte.contains(x.$1)) x,
    ];
    final migliori = vicine.where((x) => x.$2 <= soglia && x.$2 == (vicine.isEmpty ? 0 : vicine.first.$2)).toList();
    final soluzione = migliori.where((x) => esatte.contains(x.$1)).firstOrNull;
    final distinte = {for (final x in migliori) senzaAccenti(x.$1)};
    // la soluzione tra le parole più vicine: il giocatore voleva scrivere quella (sta risolvendo questo enigma)
    if (soluzione != null) {
      return Riconosciuta(soluzione.$1, esatta: true, correttaDa: scritta);
    }
    // un'altra parola si corregge da sola solo per uno sbaglio da niente (tasto vicino, lettere invertite,
    // doppia; un errore intero solo da 9 lettere): «biccere» non diventa «viceré», ma lo propone
    final daSola = t.length >= 9 ? 1.0 : .5;
    if (soluzione == null && distinte.length == 1 && migliori.first.$2 <= daSola) return Riconosciuta(migliori.first.$1, correttaDa: scritta);
    // niente di sicuro: suggerimenti, mai la soluzione né parole della sua famiglia
    String radice(String x) => x.length <= 4 ? x : x.substring(0, math.max(4, x.length - 2));
    final vietate = {for (final x in esatte) radice(piana(x))};
    final suggerimenti = <String>[];
    for (final (p, _) in vicine) {
      final pp = piana(p);
      if (esatte.contains(p) || vietate.any((r) => pp.startsWith(r) || r.startsWith(radice(pp)))) continue;
      // solo parole comuni (le prime 30.000 del vocabolario, che è in ordine di frequenza)
      final ip = _indice[p];
      if (ip == null || ip > 30000 || suggerimenti.any((s) => piana(s) == pp)) continue;
      suggerimenti.add(p);
      if (suggerimenti.length == 3) break;
    }
    return Riconosciuta(null, suggerimenti: suggerimenti);
  }

  static final _segniComposto = RegExp(r"[\s'-]");

  /// Voto di un composto: il suo nelle tabelle dell'enigma (chiave con lo spazio o attaccata), sennò il più alto fra
  /// i suoi pezzi. Stessa regola del server (eco/composti.js).
  Affinita _valutaComposta(Enigma e, String voce, String? correttaDa, [List<String>? pezzi]) {
    final n = normalizza(voce), m = mira;
    if (m != null) {
      for (final k in {n, n.replaceAll(_segni, ''), n.replaceAll(' ', ''), voce}) {
        if (m.giudicata(e.id, k)) return Affinita(m.applica(e.id, k, null), voce, correttaDa: correttaDa);
      }
    }
    final esatte = formeEsatte(e);
    Affinita? migliore;
    var mancanti = false;
    for (final p in pezzi ?? pezziComposto(voce)) {
      if (!esatte.contains(p) && _indicePercentuale(p) == null) continue;
      final a = esatte.contains(p) ? Affinita(pezzoSoluzione, p) : valuta(e, p);
      if (a.esatta) { // forma della soluzione scritta senza accento
        migliore = Affinita(pezzoSoluzione, p);
        continue;
      }
      if (a.percentuale == null) {
        mancanti = mancanti || a.datiMancanti;
      } else if (migliore == null || a.percentuale! > migliore.percentuale!) {
        migliore = a;
      }
    }
    return Affinita(migliore?.percentuale ?? (mancanti ? null : 0), voce,
        correttaDa: correttaDa, motivo: migliore?.motivo, legame: migliore?.legame, datiMancanti: migliore == null && mancanti);
  }

  /// La correzione si mostra solo se cambia qualcosa di visibile oltre al maiuscolo.
  static String? _mostraCorrezione(String giusta, String scritta) => giusta == scritta ? null : scritta;

  Affinita valuta(Enigma e, String tentativo) {
    final scritta = normalizza(tentativo);
    final originale = latina(tentativo.trim().toLowerCase()).replaceAll('’', "'").replaceAll('`', "'").replaceAll(RegExp(r'[\s\-‐‑–]+'), ' ').trim();
    if (scritta.isEmpty || scritta != originale) return Affinita(null, originale);
    // Parole nuove di Mira (non nel vocabolario, es. «rucola»): punteggio di Mira se l'ha giudicata per questo
    // enigma, sennò quello della parola equivalente che il gioco conosce (rucola → insalata). Le equivalenze
    // dell'admin e le forme della soluzione vincono sempre.
    // Anche con spazi o trattini diversi: «arc en ciel» trova «arc-en-ciel».
    final m0 = mira, nuova = m0?.chiaveNuova(scritta), eq = nuova == null ? null : m0?.nuove[nuova];
    if (m0 != null && nuova != null && eq != null && _indicePercentuale(scritta) == null && !_equivalenze.containsKey(senzaAccenti(scritta)) &&
        !formeEsatte(e).any((x) => x == scritta || (nuova != scritta && piana(x) == piana(scritta)))) {
      if (m0.giudicata(e.id, nuova)) return Affinita(m0.applica(e.id, nuova, null), nuova);
      if (eq != nuova && _indicePercentuale(eq) != null && !formeEsatte(e).contains(eq)) {
        final a = valuta(e, eq);
        return Affinita(a.percentuale, nuova, motivo: a.motivo, legame: a.legame, datiMancanti: a.percentuale == null);
      }
    }
    final r = riconosci(e, tentativo);
    final t = r.parola;
    if (t == null) return Affinita(null, scritta, suggerimenti: r.suggerimenti);
    // la parola mostrata: quella scritta se vale per l'admin (equivalenza), sennò quella corretta
    final mostrata = r.equivalenza ? scritta : t;
    if (r.esatta) return Affinita(100, mostrata, esatta: true, correttaDa: r.correttaDa);
    final somiglia = r.somiglia;
    if (somiglia != null) {
      if (m0?.giudicata(e.id, t) == true) return Affinita(m0!.applica(e.id, t, null), t, correttaDa: r.correttaDa);
      if (somiglia.isEmpty) return Affinita(0, t, correttaDa: r.correttaDa);
      // la parola del gioco più simile è la soluzione: molto vicino, mai 100 (come eco/tutte_parole.js)
      final a = valuta(e, somiglia);
      return Affinita(a.esatta ? pezzoSoluzione : a.percentuale, t, correttaDa: r.correttaDa, motivo: a.motivo, legame: a.legame, datiMancanti: a.datiMancanti);
    }
    final indice = _indicePercentuale(t);
    if (indice == null) {
      if (_composti.containsKey(piana(t))) return _valutaComposta(e, t, r.correttaDa);
      if (_verbale(t, e.lingua) != null) return _valutaComposta(e, t, r.correttaDa, [verboConParticella(t, e.lingua)!]);
      // parola nuova di Mira con la particella davanti: «la rucola»
      return t != scritta && mira?.nuove.containsKey(t) == true ? valuta(e, t) : Affinita(null, scritta);
    }
    // Lingue senza archivio di percentuali (en, es, pt, fr, de: dicembre 2026): si calcola dai vettori,
    // in base a quante parole del vocabolario sono più vicine alla soluzione del tentativo.
    // Punteggi di Mira (stessa regola in tutte le lingue, vedi [PunteggiMira]): una parola giudicata
    // prende il punteggio di Mira, senza guardare il motore di base.
    final m = mira;
    if (m != null && m.giudicata(e.id, t)) return Affinita(m.applica(e.id, t, null), mostrata, correttaDa: r.correttaDa);
    if (percentuali == null) {
      final pr = percentualeDaVettori(e.parola, t);
      return Affinita(m == null ? pr : m.applica(e.id, t, pr), mostrata, correttaDa: r.correttaDa);
    }
    final base = percentuali?.leggi(e.parola, indice);
    final pct = m == null || base == null ? base : m.applica(e.id, t, base);
    return Affinita(pct, mostrata,
        motivo: percentuali?.motivo(e.parola, indice),
        legame: percentuali?.legame(e.id, e.parola, t),
        correttaDa: r.correttaDa, datiMancanti: pct == null);
  }

  /// Vettore di una parola; per le risposte di più parole («pavo real») la media dei pezzi.
  Float32List? _vettore(String parola) {
    final p = normalizza(parola);
    final parti = _indice.containsKey(p) ? [p] : p.split(RegExp(r"[\s-]+")).where((x) => x.length >= 2).toList();
    final ids = [for (final x in parti) _indice[x]].whereType<int>().where((i) => _norme[i] > 0).toList();
    if (ids.isEmpty) return null;
    final v = Float32List(dim);
    for (final i in ids) {
      final o = i * dim;
      for (var k = 0; k < dim; k++) {
        v[k] += _vettori[o + k] / _norme[i];
      }
    }
    var n = 0.0;
    for (var k = 0; k < dim; k++) {
      n += v[k] * v[k];
    }
    n = math.sqrt(n);
    if (n == 0) return null;
    for (var k = 0; k < dim; k++) {
      v[k] /= n;
    }
    return v;
  }

  double _coseno(Float32List t, int i) {
    final ni = _norme[i];
    if (ni == 0) return -1;
    var s = 0.0;
    final o = i * dim;
    for (var k = 0; k < dim; k++) {
      s += t[k] * _vettori[o + k];
    }
    return s / ni;
  }

  /// Per ogni soluzione: le somiglianze di tutto il vocabolario, in ordine crescente (si calcola una volta).
  final _classifiche = <String, Float32List>{};

  /// Percentuale (0..99.9) di un tentativo rispetto alla soluzione, solo dai vettori: conta quante parole del
  /// vocabolario sono più vicine alla soluzione del tentativo (r) e usa 99.9 × (1 − (ln(1+r)/ln(1+N))^1.5).
  /// Così le 10 parole più vicine stanno sopra il 90%, le 100 più vicine sopra il 70%, una parola a caso vicino a 0.
  /// La stessa formula sta nel server (eco/motore_lingue.js) per i tornei.
  double? percentualeDaVettori(String soluzione, String tentativo) {
    final t = _vettore(soluzione), g = _vettore(tentativo);
    if (t == null || g == null) return null;
    final ordinate = _classifiche.putIfAbsent(soluzione, () {
      if (_classifiche.length > 20) _classifiche.remove(_classifiche.keys.first);
      final s = Float32List(_norme.length);
      for (var i = 0; i < s.length; i++) {
        s[i] = _coseno(t, i);
      }
      s.sort();
      return s;
    });
    var c = 0.0;
    for (var k = 0; k < dim; k++) {
      c += t[k] * g[k];
    }
    // quante parole hanno somiglianza maggiore (ricerca binaria sull'elenco crescente); la soluzione stessa non conta
    var lo = 0, hi = ordinate.length;
    while (lo < hi) {
      final m = (lo + hi) >> 1;
      if (ordinate[m] <= c + 1e-6) { lo = m + 1; } else { hi = m; }
    }
    final r = math.max(0, ordinate.length - lo - 1);
    return percentualeDaPosizione(r, ordinate.length);
  }

  static double percentualeDaPosizione(int r, int n) {
    final x = math.log(1 + r) / math.log(1 + n);
    return (99.9 * (1 - math.pow(x.clamp(0.0, 1.0), 1.5)) * 100).round() / 100;
  }

  /// Scala del gioco web: ancore di calibrazione, poi partenza da 0 (le parole senza legame vanno vicino a 0).
  static double scala(double grezzo) {
    var v = 99.9;
    for (var i = 1; i < _ancore.length; i++) {
      final a = _ancore[i - 1], c = _ancore[i];
      if (grezzo <= c[0]) {
        v = a[1] + (grezzo - a[0]) * (c[1] - a[1]) / (c[0] - a[0]);
        break;
      }
    }
    v = math.max(0, (v - _pavimento) * 100 / (100 - _pavimento));
    return (math.min(99.99, v) * 100).round() / 100;
  }
}
