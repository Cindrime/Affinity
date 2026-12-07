/// Messaggi scritti dal server (errori, posta, regali, diario del club, diretta dei tornei)
/// nella lingua del giocatore (QA dicembre 2026).
///
/// Il server scrive in italiano e non sa in che lingua gioca chi legge (un regalo, per
/// esempio, nasce mentre gioca l'avversario). Qui ogni frase italiana del server è un
/// modello con i suoi valori al posto di {v1}, {v2}…: `assets/lingue/server.json` dice come
/// si scrive nelle altre lingue. Una frase che non corrisponde a nessun modello resta com'è.
/// Il file si rigenera con `tool/qa/estrai_server.py` quando cambiano i testi del Worker.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'lingua.dart';

class TestiServer {
  TestiServer._();

  static Map<String, Map<String, String>> _modelli = const {};
  static final List<(RegExp, String)> _regole = [];
  static Future<void>? _carica;

  /// Da chiamare all'avvio (si può chiamare più volte).
  static Future<void> prepara() => _carica ??= () async {
        try {
          _usa(jsonDecode(await rootBundle.loadString('assets/lingue/server.json')) as Map<String, dynamic>);
        } catch (_) {}
      }();

  @visibleForTesting
  static void perProve(Map<String, dynamic> modelli) => _usa(modelli);

  static void _usa(Map<String, dynamic> j) {
    _modelli = {for (final e in j.entries) e.key: Map<String, String>.from(e.value as Map)};
    _regole
      ..clear()
      ..addAll([
        for (final k in _modelli.keys.where((k) => k.contains('{v')))
          (RegExp('^${k.split(RegExp(r'\{v\d+\}')).map(RegExp.escape).join('(.+?)')}\$', dotAll: true), k)
      ]);
    // prima i modelli più lunghi (più specifici)
    _regole.sort((a, b) => b.$2.length.compareTo(a.$2.length));
  }

  /// La frase del server nella lingua del giocatore.
  static String traduci(String testo) {
    final l = Lingua.codice.value;
    if (l == 'it' || testo.isEmpty) return testo;
    if (_modelli.isEmpty) prepara();
    final esatta = _modelli[testo]?[l];
    if (esatta != null) return esatta;
    for (final (re, k) in _regole) {
      final m = re.firstMatch(testo);
      if (m == null) continue;
      final fuori = _modelli[k]?[l];
      if (fuori == null) return testo;
      final nomi = RegExp(r'\{v(\d+)\}').allMatches(k).map((x) => x.group(0)!).toList();
      var s = fuori;
      for (var i = 0; i < nomi.length && i < m.groupCount; i++) {
        s = s.replaceFirst(nomi[i], m.group(i + 1)!);
      }
      return s;
    }
    return testo;
  }
}

/// Scorciatoia: `trServer(j['errore'])`.
String trServer(Object? testo) => TestiServer.traduci('${testo ?? ''}');
