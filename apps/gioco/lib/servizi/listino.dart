import 'aspetto_remoto.dart';

/// Prezzi e premi in monete decisi dal pannello admin (15/12/2026), senza una nuova build.
/// Arrivano nella regola `listino` del manifesto: `{"prezzi": {"aiuto-scudo": 90}, "premi": {"costellazione": 80}}`.
/// Il server delle monete ne tiene una copia (eco/listino.js), così i conti tornano sempre.
/// Voci non toccate = valori dell'app.
class Listino {
  static int _da(String gruppo, String voce, int base) {
    final g = AspettoRemoto.regola<Map>('listino', const {})[gruppo];
    final x = g is Map ? g[voce] : null;
    return x is int && x >= 0 ? x : base;
  }

  /// Prezzo di una spesa del negozio (`aiuto-gettoni3`, `aiuto-gettoni10`, `aiuto-scudo`, `esploratore`).
  static int prezzo(String voce, int base) => _da('prezzi', voce, base);

  static int get benvenuto => premio('tutorial', 20);
  static int get personale => premio('enigma-personale', 40);

  /// Monete di un premio fisso (`costellazione`, `avventura-forziere`, `missione`…).
  static int premio(String voce, int base) => _da('premi', voce, base);
}
