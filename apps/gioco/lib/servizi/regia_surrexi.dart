import 'package:motore_gioco/motore_gioco.dart';

import 'aehtra_gioco.dart';
import 'lingua.dart';

/// Memoria della singola partita. Un valore o una parola diversi non bastano
/// a trasformare la stessa battuta in un consiglio nuovo.
class RegiaSurrexi {
  final _recenti = <String>[];
  static final _variabili = RegExp(r'«[^»]+»|\d+([.,]\d+)?%?');
  static final _spazi = RegExp(r'[\s.!?,…]+');

  String _modello(String frase) => frase
      .toLowerCase()
      .replaceAll(_variabili, '#')
      .replaceAll(_spazi, ' ')
      .trim();

  bool nuova(String frase) => !_recenti.contains(_modello(frase));

  void ricorda(String frase) {
    _recenti.add(_modello(frase));
    if (_recenti.length > 5) _recenti.removeAt(0);
  }

  static int letturaMs(String frase) =>
      (1500 + frase.runes.length * 52).clamp(3200, 8500);

  /// Il primo tentativo spiega la percentuale. Poi si distingue un progresso
  /// da una deviazione e si alternano solo spunti pertinenti già tradotti.
  String consiglio(Partita p, Tentativo t, String base) {
    final migliore = p.classifica.first;
    final frasi = [
      if (t == migliore && t.percentuale >= 85) tr('Ci sei quasi, la senti?'),
      if (t == migliore && t.percentuale >= 70)
        tr('Zona calda. Confronta «{w}» con ciascun indizio.', {'w': t.parola}),
      base,
      if (t != migliore)
        tr('Tra «{altra}» e «{w}», quale si accorda meglio con gli indizi?',
            {'altra': migliore.parola, 'w': t.parola}),
      tr('Prova a usare «{w}» in una frase. Quale altra parola salta fuori?',
          {'w': migliore.parola}),
      tr('Ripensa a «{w}»: a cosa ti fa pensare il primo indizio?',
          {'w': migliore.parola}),
      tr('Riparti dalla tua parola più vicina.'),
    ];
    final valide = frasi.where((f) =>
        AehtraGioco.pulito(f) &&
        AehtraGioco.nonSvela(f, p.enigma.parola, p.enigma.forme));
    final scelta = valide.where(nuova).firstOrNull ??
        valide
            .where((f) => _recenti.isEmpty || _modello(f) != _recenti.last)
            .firstOrNull ??
        valide.firstOrNull ??
        '${Lingua.decimale(t.percentuale, 2)}%';
    ricorda(scelta);
    return scelta;
  }
}
