import 'dart:math' as math;

enum PassoPersonale { normale, recupero, slancio, respiro }

/// Un aggiustamento del sorteggio individuale. Il rating, la difficoltà
/// degli enigmi e i premi continuano a seguire le proprie regole.
class RitmoPersonale {
  final PassoPersonale passo;
  final double _bersaglio;
  final Map<String, int> _temi;
  const RitmoPersonale._(this.passo, this._bersaglio, this._temi);

  static const normale = RitmoPersonale._(PassoPersonale.normale, 0, {});

  /// Prima di questa versione una Classica poteva essere anche un duello o
  /// un tutorial. Ignoriamo le voci ambigue, le rese senza tentativi e le
  /// ripetizioni. Non usiamo la velocità di lettura né quella di scrittura.
  static RitmoPersonale leggi(
      List<Map<String, dynamic>> storico, String lingua, double elo) {
    // Oltre gli estremi del catalogo l'Elo continua ad evolvere. Usiamo
    // solo per il sorteggio la fascia giocabile più vicina.
    final livello = elo.clamp(850.0, 1750.0).toDouble();
    final visti = <String>{};
    final ultimi = <int>[];
    final temi = <String, int>{};
    var ultimaFascia = livello;
    var superato = false;
    for (final (n, r) in storico.take(60).indexed) {
      if (r['libera'] != true || r['l'] != lingua || r['m'] != 'classic') {
        continue;
      }
      final id = r['id'], i = r['i'], t = r['t'], risolta = r['r'];
      if (id is! String ||
          id.isEmpty ||
          i is! int ||
          i < 1 ||
          t is! int ||
          t < 1 ||
          risolta is! bool ||
          !visti.add(id)) {
        continue;
      }
      final esito = !risolta || (i >= 4 && t >= 6) || t >= 10
          ? -1
          : i <= 2 && t <= 4 && r['ripasso'] != true
              ? 1
              : 0;
      final tema = r['tema'];
      if (tema is String && tema.isNotEmpty && r['ripasso'] != true) {
        temi[tema] = (temi[tema] ?? 0) + esito;
      }
      // Per la sequenza recente cerchiamo al massimo nelle ultime dodici
      // partite. Lo storico più lontano dà solo un'indicazione sui temi.
      if (n >= 12 || ultimi.length >= 3) continue;
      final fascia = r['fascia'];
      if (ultimi.isEmpty && fascia is num && fascia >= 850 && fascia <= 1750) {
        ultimaFascia = fascia.toDouble();
        superato = risolta && ultimaFascia >= livello + 90;
      }
      ultimi.add(esito);
    }
    // Una fascia vale 150 punti. Dopo due difficoltà consecutive teniamo
    // conto anche dell'ultimo livello giocato, se è sotto il rating.
    if (ultimi.length >= 2 && ultimi[0] == -1 && ultimi[1] == -1) {
      return RitmoPersonale._(PassoPersonale.recupero,
          math.max(850, math.min(livello, ultimaFascia) - 150), temi);
    }
    if (superato) {
      return RitmoPersonale._(
          PassoPersonale.respiro, math.max(850, livello - 45), temi);
    }
    if (ultimi.length == 3 && ultimi.every((e) => e == 1)) {
      return RitmoPersonale._(PassoPersonale.slancio,
          math.min(1750, math.min(livello, ultimaFascia) + 150), temi);
    }
    return normale;
  }

  /// Mantiene una possibilità per ogni candidato. Nei cataloghi quasi tutti
  /// dello stesso livello contano anche i temi con almeno due esiti concordi.
  double fattore(double difficolta, String? tema) {
    if (passo == PassoPersonale.normale) return 1;
    final distanza = (difficolta - _bersaglio) / 85;
    final peso = 1 +
        (passo == PassoPersonale.respiro ? 5 : 12) / (1 + distanza * distanza);
    final evidenza =
        (_temi[tema] ?? 0) * (passo == PassoPersonale.slancio ? -1 : 1);
    return peso *
        (evidenza >= 2
            ? 1.65
            : evidenza <= -2
                ? .65
                : 1);
  }
}
