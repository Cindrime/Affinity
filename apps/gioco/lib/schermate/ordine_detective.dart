import 'dart:math';

import '../servizi/creazioni.dart';

/// Solo l'ordine visivo. Le chiavi delle prove, i fili del taccuino e le
/// deduzioni del Corvo continuano a riferirsi agli indici nel caso originale.
/// Conserviamo le permutazioni (non un seed legato a una versione di Dart).
class OrdineDetective {
  final List<int> persone;
  final List<List<int>> prove;
  final List<int> spiegazioni;
  const OrdineDetective._(this.persone, this.prove, this.spiegazioni);

  Map<String, Object> get dati => {
        'persone': persone,
        'prove': prove,
        'spiegazioni': spiegazioni,
      };

  factory OrdineDetective.nuovo(Caso c, {Random? casuale}) {
    final rnd = casuale ?? Random();
    List<int> mescola(List elementi) =>
        elementi.asMap().keys.toList()..shuffle(rnd);
    return OrdineDetective._(
      mescola(c.sospettati),
      [for (final capitolo in c.capitoli) mescola(capitolo.indizi)],
      mescola(c.spiegazioni),
    );
  }

  /// Le indagini già iniziate conservano la numerazione che il giocatore ha
  /// visto. Nei vecchi segnalibri solo le spiegazioni erano già mescolate.
  factory OrdineDetective.riprendi(Caso c, Object? dati) {
    final m = dati is Map ? dati : const {};
    List<int> leggi(List elementi, Object? salvati, {bool mescola = false}) {
      final originali = elementi.asMap().keys.toList();
      if (salvati is List &&
          salvati.length == originali.length &&
          salvati.every((i) => i is int && i >= 0 && i < elementi.length) &&
          salvati.toSet().length == elementi.length) {
        return List<int>.from(salvati);
      }
      if (mescola) originali.shuffle();
      return originali;
    }

    final righe = m['prove'];
    return OrdineDetective._(
      leggi(c.sospettati, m['persone']),
      [
        for (final (n, cap) in c.capitoli.indexed)
          leggi(
              cap.indizi, righe is List && n < righe.length ? righe[n] : null),
      ],
      leggi(c.spiegazioni, m['spiegazioni'], mescola: true),
    );
  }
}
