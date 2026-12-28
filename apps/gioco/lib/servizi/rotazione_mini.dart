import 'dart:math';
import 'dart:typed_data';

/// Solo contenuti effettivamente mostrati, per la sessione corrente. Le
/// partite possono cambiare lingua o profilo senza passarsi le ultime scelte.
/// Nessuna scrittura su disco per manche, nessuna risposta del giocatore.
enum SerieMini {
  catena(6),
  intruso(9),
  ponte(20),
  ordina(10),
  svela(30);

  const SerieMini(this.memoria);
  final int memoria;
}

class RotazioneMini {
  static final _sessioni = Expando<RotazioneMini>();
  final String profilo;
  final String lingua;
  final _recenti = <SerieMini, Set<String>>{};

  RotazioneMini._(this.profilo, this.lingua);

  static RotazioneMini di(Object gioco, String profilo, String lingua) {
    final attuale = _sessioni[gioco];
    if (attuale != null &&
        attuale.profilo == profilo &&
        attuale.lingua == lingua) {
      return attuale;
    }
    return _sessioni[gioco] = RotazioneMini._(profilo, lingua);
  }

  /// Prima le novità, poi le riserve. Per cataloghi piccoli, preserva
  /// l'imprevedibilità rimescolando le riserve più vecchie ogni volta.
  List<String> ordine(
      SerieMini serie, Iterable<String> disponibili, Random rnd) {
    final nuove = disponibili.toSet();
    final riserve = <String>[];
    for (final voce in _recenti[serie] ?? const <String>{}) {
      if (nuove.remove(voce)) riserve.add(voce);
    }
    final ordine = nuove.toList()..shuffle(rnd);
    if (riserve.length > 1) {
      // Quando si esaurisce il mazzo non ripartire sempre dalla stessa
      // sequenza. Il gruppo più recente rimane in fondo, dal più vecchio.
      final n = max(0, riserve.length - (nuove.length + riserve.length) ~/ 2);
      if (n > 1) riserve.setRange(0, n, riserve.take(n).toList()..shuffle(rnd));
    }
    return ordine..addAll(riserve);
  }

  void mostra(SerieMini serie, String voce) {
    final recenti = _recenti.putIfAbsent(serie, () => <String>{});
    recenti
      ..remove(voce)
      ..add(voce);
    if (recenti.length > serie.memoria) recenti.remove(recenti.first);
  }
}

/// Per le rivincite conserva solo il confronto con la soglia (ignoto,
/// sotto o sopra), mai le percentuali. Massimo 64 KiB di confronti.
/// Con cataloghi molto grandi si valutano unicamente le coppie richieste.
class MemoriaPonte {
  final _indici = <String, int>{};
  Uint8List? _esiti;
  Object? _motore;

  void prepara(List<String> ordine, Object motore) {
    if (ordine.length > 256) {
      _esiti = null;
      _motore = null;
      _indici.clear();
      return;
    }
    if (identical(motore, _motore) &&
        ordine.length == _indici.length &&
        ordine.every(_indici.containsKey)) return;
    _motore = motore;
    _indici.clear();
    for (final (i, w) in ordine.indexed) {
      _indici[w] = i;
    }
    _esiti = Uint8List(ordine.length * ordine.length);
  }

  bool collegati(String a, String b, double Function(String, String) valore) {
    const soglia = 25.0;
    final dati = _esiti;
    if (dati == null) return valore(a, b) >= soglia;
    final i = _indici[a]! * _indici.length + _indici[b]!;
    if (dati[i] == 0) dati[i] = valore(a, b) >= soglia ? 2 : 1;
    return dati[i] == 2;
  }
}

/// Prima i ponti validi sul primo lato. Sul secondo basta il primo
/// collegamento valido, senza calcolare tutte le altre percentuali.
(String, String)? coppiaConPonte(List<String> ordine, Set<String> usate,
    bool Function(String, String) collegati) {
  for (final a in ordine.where((x) => !usate.contains(x)).take(30)) {
    final ponti = {
      for (final w in ordine)
        if (w != a && collegati(a, w)) w,
    };
    if (ponti.isEmpty) continue;
    for (final b in ordine) {
      if (b == a || usate.contains(b) || ponti.contains(b)) continue;
      if (collegati(b, a)) continue;
      if (ponti.any((w) => collegati(b, w))) return (a, b);
    }
  }
  return null;
}
