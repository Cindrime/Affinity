import 'package:motore_gioco/motore_gioco.dart';

/// Solo per i mondi privi di tracciato. La difficoltà resta quella ufficiale.
/// A parità di fascia alterniamo risposte più brevi e più lunghe, usando la
/// chiave italiana stabile per non spostare le tappe al cambio di lingua.
List<String> tappeNuove(
  Iterable<Enigma> enigmi,
  double Function(Enigma) difficolta,
) {
  final ordinati = [
    for (final e in enigmi)
      (id: e.id, fascia: difficolta(e), lettere: e.parolaItaliana.runes.length),
  ]..sort((a, b) {
      final d = a.fascia.compareTo(b.fascia);
      if (d != 0) return d;
      final l = a.lettere.compareTo(b.lettere);
      return l == 0 ? a.id.compareTo(b.id) : l;
    });
  assert(ordinati.length >= 10);
  // Teniamo una sfida per il boss, se il catalogo lo consente. Due pause
  // (tappe 4 e 7) prima della salita conclusiva, anche in un tema ampio.
  final ultimo = ordinati.length > 10 ? ordinati.length - 2 : 9;
  return [
    for (final rango in const [0, 2, 4, 1, 5, 7, 3, 6, 8, 9])
      ordinati[rango * ultimo ~/ 9].id,
  ];
}
