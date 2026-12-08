import 'package:motore_gioco/motore_gioco.dart';

import 'dati.dart';

/// Parola calda del giorno (dicembre 2026): una parola della mappa a una sola scoperta
/// dall'accendersi. In Home si gioca il suo enigma: chi lo risolve la accende per tutti e ne
/// diventa lo Scopritore. La parola resta nascosta finché non la trovi.
class ParolaCalda {
  static Enigma? _oggi;
  static String? _giorno;
  static Future<Enigma?>? _carica;

  /// L'enigma della parola calda di oggi, se c'è (una richiesta al giorno, poi dalla memoria).
  static Future<Enigma?> di(Gioco g) {
    final oggi = Progressi.giorno(DateTime.now());
    if (_giorno == oggi && _carica != null) return _carica!;
    _giorno = oggi;
    return _carica = _trova(g, oggi);
  }

  /// Già caricata oggi (senza aspettare): null se non c'è o non è ancora arrivata.
  static Enigma? get pronta => _giorno == Progressi.giorno(DateTime.now()) ? _oggi : null;

  static Future<Enigma?> _trova(Gioco g, String oggi) async {
    final dati = await g.scaricaMappa();
    if (dati == null) return null;
    _oggi = scegli(g, dati, oggi);
    return _oggi;
  }

  /// Sceglie, sempre la stessa per tutti nello stesso giorno, tra le parole spente a cui manca
  /// una sola scoperta e che il giocatore non ha ancora risolto.
  static Enigma? scegli(Gioco g, Map<String, dynamic> dati, String oggi) {
    final soglia = (dati['soglia'] as num? ?? 5).toInt();
    final mondo = dati['parole'] as Map? ?? const {};
    final calde = <String>[
      for (final e in mondo.entries)
        if (e.value is Map && (e.value as Map)['s'] != true && ((e.value as Map)['c'] as num? ?? 0) >= soglia - 1) e.key.toString(),
    ]..sort();
    if (calde.isEmpty) return null;
    final h = oggi.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0x7fffffff);
    for (var i = 0; i < calde.length; i++) {
      final p = calde[(h + i) % calde.length];
      final e = g.catalogo.liberi.where((x) => x.parolaItaliana == p && !g.progressi.risolti.contains(x.id) && !g.catalogoFermi.contains(x.id)).firstOrNull;
      if (e != null) return e;
    }
    return null;
  }
}
