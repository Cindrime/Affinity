import 'package:motore_gioco/motore_gioco.dart';

/// Una sola vittoria per ID. Lo storico preesistente può già avere scartato
/// la prima vittoria, quindi una riga recuperata non viene chiamata "prima".
class RicordoStella {
  final String parola;
  final String? lingua, quando;
  final int? tentativi, indizi, secondi;
  final bool prima;

  const RicordoStella._(this.parola, this.lingua, this.quando, this.tentativi,
      this.indizi, this.secondi, this.prima);

  factory RicordoStella.vinta(Partita p, {required bool prima}) =>
      RicordoStella._(
          p.enigma.parola,
          p.enigma.lingua,
          DateTime.now().toIso8601String().substring(0, 19),
          p.tentativi.length,
          p.indiziUsati,
          p.durata.inSeconds,
          prima);

  // Formato compatto, con le stesse chiavi dello storico per i campi comuni.
  Map<String, dynamic> toJson() => {
        'p': parola,
        if (lingua != null) 'l': lingua,
        if (quando != null) 'q': quando,
        if (tentativi != null) 't': tentativi,
        if (indizi != null) 'i': indizi,
        if (secondi != null) 's': secondi,
        if (prima) 'prima': true,
      };

  static RicordoStella? _leggi(Map r, {required bool storico}) {
    final parola = r['p'], lingua = r['l'], data = r['q'];
    if (parola is! String || parola.trim().isEmpty) return null;
    int? numero(Object? n) => n is int && n >= 0 ? n : null;
    return RicordoStella._(
      parola,
      lingua is String && Enigma.lingueGioco.contains(lingua) ? lingua : null,
      data is String && DateTime.tryParse(data) != null ? data : null,
      numero(r['t']),
      numero(r['i']),
      numero(r['s']),
      !storico && r['prima'] == true,
    );
  }

  static Map<String, RicordoStella> carica(Map dati, Set<String> risolti) {
    final stelle = <String, RicordoStella>{};
    final salvate = dati['stelle'];
    if (salvate is Map) {
      for (final id in risolti) {
        final r = salvate[id];
        if (r is! Map) continue;
        final ricordo = _leggi(r, storico: false);
        if (ricordo != null) stelle[id] = ricordo;
      }
    }
    // Nel vecchio registro le partite sono in ordine inverso. L'ID è
    // indispensabile perché una parola può appartenere a più enigmi.
    final righe = dati['storico'];
    if (righe is List) {
      for (final r in righe.reversed.whereType<Map>()) {
        final id = r['id'];
        if (r['r'] != true ||
            id is! String ||
            !risolti.contains(id) ||
            stelle.containsKey(id)) continue;
        final ricordo = _leggi(r, storico: true);
        if (ricordo != null) stelle[id] = ricordo;
      }
    }
    return stelle;
  }

  /// In caso di vittorie su due dispositivi, conserva la più antica
  /// documentabile. A parità di data si preferisce quella certificata.
  RicordoStella unisci(RicordoStella altra) {
    final a = quando, b = altra.quando;
    // I vecchi salvataggi indicano solo i minuti. La stessa partita
    // "14:30" non deve scavalcare la sua scheda completa "14:30:27".
    if (a != null && b != null && !a.startsWith(b) && !b.startsWith(a)) {
      return a.compareTo(b) < 0 ? this : altra;
    }
    if (prima != altra.prima) return prima ? this : altra;
    return a == null ? altra : this;
  }
}
