import 'dart:convert';
import 'package:affinity/servizi/parola_settimana.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Parola attiva nella lingua richiesta', () async {
    String? via;
    final parola = await parolaSettimana((p) async {
      via = p;
      return (
        stato: 200,
        dati: utf8.encode(
            '{"version":1,"attivo":true,"lingua":"pt-BR","parola":"ação"}')
      );
    }, 'pt');
    expect(via, '/api/parola-settimana?lingua=pt');
    expect(parola, 'ação');
  });
  test('Nessuna parola se spenta, vuota o non disponibile', () async {
    for (final (stato, corpo) in [
      (200, '{"version":1,"attivo":false,"parola":"x"}'),
      (200, '{"version":1,"attivo":true,"parola":" "}'),
      (200, '{"version":2,"attivo":true,"parola":"x"}'),
      (404, ''),
      (204, ''),
      (503, ''),
    ]) {
      expect(
          await parolaSettimana(
              (_) async => (stato: stato, dati: utf8.encode(corpo)), 'de'),
          isNull);
    }
    expect(await parolaSettimana((_) async => throw Exception(), 'it'), isNull);
  });
}
