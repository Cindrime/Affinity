import 'dart:convert';

import 'testo.dart';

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

  /// Le parole nuove scritte con spazi o trattini («arc-en-ciel»), per come le scrive il giocatore senza segni.
  late final Map<String, String> _nuoveComposte = {
    for (final k in nuove.keys) if (k.contains(' ') || k.contains('-')) piana(k): k,
  };

  /// La chiave di [nuove] per ciò che ha scritto il giocatore: uguale, oppure con spazi e trattini diversi.
  String? chiaveNuova(String scritta) => nuove.containsKey(scritta) ? scritta : _nuoveComposte[piana(scritta)];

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

  /// Punteggi vuoti con i parametri del server: per quando il file della lingua non è ancora sul telefono ma il
  /// server risponde (i legami arrivano enigma per enigma con [mettiDalServer]).
  static PunteggiMira soloServer(String versione, String lingua, double scala, double tetto) =>
      PunteggiMira._(versione, lingua, scala, tetto, {});

  // Legami letti dal server (19/12/2026, Andrei: «tutti i legami letti dal server; quelli scaricati solo se offline»):
  // per gli enigmi che il server ha mandato valgono quelli (tutti, anche i deboli che il file non ha), per gli altri
  // il file scaricato.
  final Map<String, Map<String, int>> _dalServer = {};

  /// Mette i legami di un enigma arrivati dal server (GET /api/affinita/mira/<lingua>/enigma/<id>, campo `righe`:
  /// "\nparola\tcentesimi…"; null = Mira non ha punteggi per quell'enigma).
  void mettiDalServer(String id, String? righe) {
    final m = <String, int>{};
    if (righe != null) {
      for (final r in righe.split('\n')) {
        final t = r.indexOf('\t');
        if (t <= 0) continue;
        final v = int.tryParse(r.substring(t + 1));
        if (v != null) m[r.substring(0, t)] = v;
      }
    }
    if (righe == null && !_soluzioni.containsKey(id)) return; // nessun punteggio né qui né sul server: resta il motore di base
    _dalServer[id] = m;
    if (_dalServer.length > 64) _dalServer.remove(_dalServer.keys.first); // solo gli ultimi enigmi giocati
  }

  /// Tiene i legami arrivati dal server nel file nuovo che prende il posto di [vecchio] (stessa lingua).
  void ereditaDalServer(PunteggiMira? vecchio) {
    if (vecchio == null || identical(vecchio, this) || vecchio.lingua != lingua) return;
    vecchio._dalServer.forEach((id, m) => _dalServer.putIfAbsent(id, () => m));
  }

  /// Il server ha già mandato i legami di questo enigma?
  bool dalServer(String id) => _dalServer.containsKey(id);

  Map<String, int>? _di(String id) => _dalServer[id] ?? _soluzioni[id];

  int get enigmi => _soluzioni.length;
  bool ha(String id) => _di(id) != null;

  /// Percentuale finale (0-100) di [parola] per l'enigma [id], dato il motore di base [base]
  /// (null se manca). Enigma senza punteggi: torna [base] com'è.
  double? applica(String id, String parola, double? base) {
    final s = _di(id);
    if (s == null) return base;
    final v = s[parola];
    if (v != null) return v / 100;
    if (base == null) return null;
    final x = base * scala;
    return ((x < tetto ? x : tetto) * 100).round() / 100;
  }

  /// La parola è stata giudicata da Mira per questo enigma?
  bool giudicata(String id, String parola) => _di(id)?.containsKey(parola) ?? false;
}
