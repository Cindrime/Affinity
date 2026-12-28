import 'enigma.dart';

// Stessa parola, indizi diversi (28/12/2026): sono due enigmi, si giocano tutti e due.
// Stessa regola del server (eco/varianti_enigma.js).

const _accenti = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ç': 'c', 'ñ': 'n',
};
final _parola = RegExp(r'[\p{L}\p{N}]+', unicode: true);

List<String> _tutte(String t) =>
    [for (final m in _parola.allMatches(t.toLowerCase().split('').map((c) => _accenti[c] ?? c).join())) m[0]!];

/// Due indizi dicono la stessa cosa con (quasi) le stesse parole?
bool indizioSimile(String a, String b) {
  final ta = _tutte(a), tb = _tutte(b);
  if (ta.join(' ') == tb.join(' ')) return true;
  final x = ta.where((p) => p.length > 3).toSet(), y = tb.where((p) => p.length > 3).toSet();
  if (x.isEmpty || y.isEmpty) return false;
  final comuni = x.intersection(y).length;
  return comuni / (x.length + y.length - comuni) >= 0.6;
}

/// Due enigmi con la stessa parola, nella lingua in cui sono mostrati, sono lo stesso enigma?
/// Sì se almeno 3 indizi sono uguali o quasi.
bool quasiUguali(Enigma a, Enigma b) {
  final x = a.indizi.take(5).toList(), y = b.indizi.take(5).toList();
  if (x.isEmpty || y.isEmpty) return false;
  final soglia = [3, x.length, y.length].reduce((m, n) => m < n ? m : n);
  return x.where((t) => y.any((u) => indizioSimile(t, u))).length >= soglia;
}
