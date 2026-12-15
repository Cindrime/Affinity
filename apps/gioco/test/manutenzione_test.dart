import 'dart:convert';
import 'package:affinity/schermate/manutenzione.dart';
import 'package:affinity/servizi/indirizzo_server.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(() => manutenzione.value = null);
  testWidgets(
      '503, fine locale, riprova una sola lettura e conserva la schermata',
      (t) async {
    final richieste = <String>[];
    final s = ServerGioco(
        base: 'https://example.org',
        client: MockClient((r) async {
          richieste.add('${r.method} ${r.url.path}');
          if (r.method == 'GET') return http.Response('{}', 200);
          return http.Response.bytes(
              utf8.encode(
                  '{"codice":"manutenzione","errore":"Attesa","fine":"2026-12-14T03:45Z"}'),
              503,
              headers: {'retry-after': '4'});
        }));
    await t.pumpWidget(
        const MaterialApp(home: Manutenzione(child: Text('Prima'))));
    await s.post('/esempio', {});
    await t.pump();
    expect(find.text('Attesa'), findsOneWidget);
    expect(find.text('Prima'), findsNothing);
    final data = DateTime.parse('2026-12-14T03:45Z').toLocal();
    final ora =
        TimeOfDay.fromDateTime(data).format(t.element(find.text('Attesa')));
    expect(find.textContaining(ora), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    expect(richieste.length, 1);
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(richieste, ['POST /esempio', 'GET /api/eventi']);
    expect(find.text('Prima'), findsOneWidget);
  });
  test('Ignora 503 generici, dati errati e funzione spenta', () async {
    for (final corpo in [
      '{}',
      '{',
      '{"codice":"manutenzione","attivo":false,"errore":"x","fine":"2030-01-01T00:00Z"}'
    ]) {
      final s = ServerGioco(
          base: 'https://example.org',
          client: MockClient((_) async => http.Response(corpo, 503)));
      expect((await s.get('/test')).statusCode, 503);
      expect(manutenzione.value, isNull);
    }
  });
}
