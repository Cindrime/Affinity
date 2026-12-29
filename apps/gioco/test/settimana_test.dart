import 'package:affinity/servizi/settimana.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('La settimana include la domenica intera anche al cambio ora', () {
    for (final fine in [
      DateTime(2026, 3, 30),
      DateTime(2026, 10, 26),
      DateTime(2026, 1, 5)
    ]) {
      final lunedi =
          lunediLocale(DateTime(fine.year, fine.month, fine.day + 3, 8));
      expect(lunedi, fine);
      final dati = settimanaPrecedente([
        for (final giorno in [-8, -7, -1, 0])
          {
            'q': DateTime(fine.year, fine.month, fine.day + giorno,
                    giorno == -7 ? 0 : 23, 1)
                .toIso8601String()
          },
      ], lunedi);
      expect(dati.partite, 2);
      expect(dati.giorni, 2);
    }
  });

  test('Lo storico parziale non inventa medie o record', () {
    final lunedi = DateTime(2026, 3, 30);
    final storico = <Map<String, dynamic>>[
      {'q': '20260323', 'r': true, 's': '?', 'i': null},
      {'q': '2026-03-23T23:59', 'r': false, 's': 1},
      {'q': 'data assente', 'r': true, 's': 2},
      {'q': '2026-03-25', 'r': true, 'p': 'notte', 's': -3},
    ];
    final parziale = settimanaPrecedente(storico, lunedi);
    expect(parziale.veloce, isNull);
    expect(parziale.indizi, isNull);
    final dati = settimanaPrecedente([
      ...storico,
      {'q': '2026-03-26', 'p': 'luce', 'r': true, 'i': 2, 's': 19},
      {'q': '2026-03-27', 'p': 'alba', 'r': true, 'i': 3, 's': 10},
    ], lunedi);
    expect(dati.partite, 5);
    expect(dati.giorni, 4);
    expect(dati.vinte, 4);
    expect(dati.veloce, (parola: 'alba', secondi: 10));
    expect(dati.indizi, 2.5);
  });
}
