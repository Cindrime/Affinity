import 'package:affinity/widget/condividi.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? link(
          {String lingua = 'it',
          String id = 'D-1.2',
          bool attiva = true,
          bool risolta = true,
          int indizi = 2}) =>
      linkSchedaDaily(
          attiva: attiva,
          lingua: lingua,
          id: id,
          risolta: risolta,
          indizi: indizi);
  test('Solo lingua, id, esito e conteggio nel link pubblico', () {
    for (final l in ['it', 'en', 'de', 'es', 'fr', 'pt']) {
      final codice = l == 'pt' ? 'pt-BR' : l;
      expect(link(lingua: l),
          'https://cindrime.eu/daily/scheda/$codice/D-1.2/1/2');
      expect(link(lingua: l, risolta: false, indizi: 5),
          'https://cindrime.eu/daily/scheda/$codice/D-1.2/0/5');
    }
  });
  test(
      'Interruttore spento o dati non validi conservano la condivisione precedente',
      () {
    expect(link(attiva: false), isNull);
    expect(link(lingua: 'xx'), isNull);
    for (final id in ['', '../x', 'a?b', 'a#b', 'a' * 81]) {
      expect(link(id: id), isNull);
    }
    for (final n in [0, 6]) {
      expect(link(indizi: n), isNull);
    }
  });
}
