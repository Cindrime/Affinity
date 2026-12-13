import 'dart:convert';

/// Punteggi di affinità dati da Mira (13/12/2026), UGUALI IN TUTTE LE 6 LINGUE: albero/pino = tree/pine.
/// Per ogni enigma (id) le parole giudicate e il punteggio in centesimi. L'app li scarica dal server
/// (GET /api/affinita/mira/<lingua>), stessi file e stessa regola dei tornei (eco/affinita_mira.js).
/// Regola: parola giudicata → punteggio di Mira; altre parole dello stesso enigma → motore di base × [scala],
/// al massimo [tetto]; enigmi senza punteggi → motore di base com'era.
class PunteggiMira {
  final String versione;
  final String lingua;
  final double scala;
  final double tetto;
  final Map<String, Map<String, int>> _soluzioni;

  /// Parole che il vocabolario della lingua non ha (es. «rucola»), ognuna con l'equivalente che il gioco conosce
  /// (rucola → insalata): dove Mira non l'ha giudicata, vale come il suo equivalente.
  final Map<String, String> nuove;

  PunteggiMira._(this.versione, this.lingua, this.scala, this.tetto, this._soluzioni, [this.nuove = const {}]);

  /// Dal JSON del server; null se non è valido.
  static PunteggiMira? daJson(String testo) {
    try {
      final j = jsonDecode(testo);
      if (j is! Map || j['formato'] != 1 || j['versione'] is! String || j['lingua'] is! String || j['soluzioni'] is! Map) return null;
      final s = <String, Map<String, int>>{};
      (j['soluzioni'] as Map).forEach((id, parole) {
        if (parole is Map) s[id.toString()] = {for (final e in parole.entries) if (e.value is num) e.key.toString(): (e.value as num).toInt()};
      });
      final n = <String, String>{};
      final jn = j['nuove'];
      if (jn is Map) jn.forEach((k, v) { if (v is String && v.isNotEmpty) n[k.toString()] = v; });
      return PunteggiMira._(j['versione'] as String, j['lingua'] as String, (j['scala'] as num? ?? 1).toDouble(), (j['tetto'] as num? ?? 100).toDouble(), s, n);
    } catch (_) {
      return null;
    }
  }

  int get enigmi => _soluzioni.length;
  bool ha(String id) => _soluzioni.containsKey(id);

  /// Percentuale finale (0-100) di [parola] per l'enigma [id], dato il motore di base [base]
  /// (null se manca). Enigma senza punteggi: torna [base] com'è.
  double? applica(String id, String parola, double? base) {
    final s = _soluzioni[id];
    if (s == null) return base;
    final v = s[parola];
    if (v != null) return v / 100;
    if (base == null) return null;
    final x = base * scala;
    return ((x < tetto ? x : tetto) * 100).round() / 100;
  }

  /// La parola è stata giudicata da Mira per questo enigma?
  bool giudicata(String id, String parola) => _soluzioni[id]?.containsKey(parola) ?? false;
}
