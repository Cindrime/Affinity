import 'dart:convert';
import 'package:affinity/servizi/caso_settimana.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Il titolo viene dal server nella lingua del giocatore', () async {
    final caso = await casoSettimana(
        (_) async => (
              stato: 200,
              dati: utf8.encode(
                  '{"caso":{"id":"caso-19","titoli":{"it":"A","pt-BR":"B"}}}')
            ),
        'pt');
    expect(caso, (id: 'caso-19', titolo: 'B'));
  });
  test('Nessuna copertina per caso spento, assente, lingua mancante o errore',
      () async {
    for (final (stato, corpo) in [
      (200, '{"attivo":false,"caso":{"id":"caso-19","titoli":{"fr":"A"}}}'),
      (200, '{"caso":null}'),
      (200, '{"caso":{"id":"caso-19","titoli":{"it":"A"}}}'),
      (200, '{"caso":{"id":"x","titoli":{"fr":"A"}}}'),
      (204, ''),
      (404, ''),
      (500, ''),
    ]) {
      expect(
          await casoSettimana(
              (_) async => (stato: stato, dati: utf8.encode(corpo)), 'fr'),
          isNull);
    }
    expect(await casoSettimana((_) async => throw Exception(), 'it'), isNull);
  });
}
