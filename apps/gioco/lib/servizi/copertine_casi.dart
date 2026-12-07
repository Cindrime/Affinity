import 'dart:convert';
import 'dart:typed_data';
import 'dati.dart';
import 'lingua.dart';
import 'segnalibro_storie.dart';
import 'widget_home.dart';

/// Copertine e sfondi dei casi Detective fatti da Mira sul server (eco/copertine_casi.js),
/// condivisi tra la pagina Storie e la schermata Detective. Solo i casi pronti (caso-N) li hanno:
/// se un'immagine manca resta l'arte di sempre.
class CopertineCasi {
  static final Map<String, Uint8List> _immagini = {};
  static final Map<String, Future<Uint8List?>> _inCorso = {};
  static final Set<String> _mancanti = {};

  static bool valido(String? id) => id != null && RegExp(r'^caso-\d+$').hasMatch(id);

  /// L'immagine se è già stata scaricata, senza aspettare.
  static Uint8List? subito(String? id, String tipo) => valido(id) ? _immagini['$id:$tipo'] : null;

  static Future<Uint8List?> carica(Gioco g, String? id, String tipo) {
    if (!valido(id)) return Future.value(null);
    final chiave = '$id:$tipo';
    final b = _immagini[chiave];
    if (b != null) return Future.value(b);
    if (_mancanti.contains(chiave)) return Future.value(null);
    return _inCorso[chiave] ??= () async {
      try {
        final r = await g.server.get('/api/casi/img/$id/$tipo', attesa: const Duration(seconds: 15));
        if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) return _immagini[chiave] = r.bodyBytes;
        if (r.statusCode == 404) _mancanti.add(chiave);
      } catch (_) {}
      return null;
    }()
        // il corpo con le graffe non restituisce il Future tolto: altrimenti whenComplete aspetterebbe sé stesso
        .whenComplete(() {
      _inCorso.remove(chiave);
    });
  }

  /// Dimentica un'immagine (l'admin l'ha cambiata): la prossima volta si riscarica.
  static void dimentica(String id, String tipo) {
    _immagini.remove('$id:$tipo');
    _mancanti.remove('$id:$tipo');
  }

  static List<Map<String, dynamic>>? _elenco;
  static DateTime? _quandoElenco;

  /// L'ultimo elenco dei casi pronti conosciuto, senza aspettare il server.
  static List<Map<String, dynamic>>? get elencoNoto => _elenco;

  /// Tutti i casi pronti (per la vetrina del Detective), con i dati completi per aprirli.
  static Future<List<Map<String, dynamic>>?> elenco(Gioco g, {bool forza = false}) async {
    if (!forza && _elenco != null && _quandoElenco != null && DateTime.now().difference(_quandoElenco!) < const Duration(minutes: 5)) {
      return _elenco;
    }
    try {
      final r = await g.server.get('/api/casi');
      if (r.statusCode != 200) return _elenco;
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      _elenco = [
        for (final x in j['casi'] as List? ?? const [])
          if (x is Map && valido(x['id']?.toString())) Map<String, dynamic>.from(x),
      ];
      _quandoElenco = DateTime.now();
    } catch (_) {}
    return _elenco;
  }

  static const _kGiocati = 'detective_casi_giocati';

  /// I casi già aperti su questo telefono.
  static Set<String> giocati(Gioco g) => (g.prefs.getStringList(_kGiocati) ?? const []).toSet();
  static ({String id, String titolo})? _prossimo;
  static DateTime? _quando;

  /// L'ultimo prossimo caso conosciuto, senza aspettare il server.
  static ({String id, String titolo})? get prossimoNoto => _prossimo;

  /// Il prossimo caso pronto non ancora giocato su questo telefono (solo id e titolo, per la copertina).
  static Future<({String id, String titolo})?> prossimo(Gioco g) async {
    final giocati = (g.prefs.getStringList(_kGiocati) ?? const []).toSet();
    if (_quando != null && DateTime.now().difference(_quando!) < const Duration(minutes: 5) &&
        (_prossimo == null || !giocati.contains(_prossimo!.id))) {
      return _prossimo;
    }
    try {
      final r = await g.server.get('/api/casi');
      if (r.statusCode != 200) return _prossimo;
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      _prossimo = null;
      for (final x in j['casi'] as List? ?? const []) {
        final id = x is Map ? x['id']?.toString() : null;
        if (!valido(id) || giocati.contains(id)) continue;
        _prossimo = (id: id!, titolo: (x['titolo'] ?? '').toString().trim());
        break;
      }
      _quando = DateTime.now();
    } catch (_) {}
    return _prossimo;
  }

  /// Widget «Detective» della Home dell'iPhone: le copertine di 3 casi (in corso, nuovi, letti).
  /// Usa l'elenco già in memoria se recente (5 minuti) e ridisegna il widget solo se cambia.
  static Future<void> aggiornaWidget(Gioco g) async {
    if (!WidgetHome.attivo) return;
    final l = await elenco(g);
    if (l == null) return;
    ({String id, String titolo})? inCorso;
    try {
      final j = SegnalibroStorie.leggi(g, 'indagine');
      final c = j['caso'];
      if (c is Map && valido(c['id']?.toString())) inCorso = (id: c['id'].toString(), titolo: (c['titolo'] ?? '').toString());
    } catch (_) {}
    final casi = WidgetHome.scegliCasi(l, giocati: giocati(g), inCorso: inCorso);
    await WidgetHome.aggiornaCasi(casi, (id) => carica(g, id, 'copertina'), lingua: Lingua.codice.value);
  }
}
