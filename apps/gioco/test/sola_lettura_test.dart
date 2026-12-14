import 'dart:convert';
import 'package:affinity/schermate/manutenzione.dart';
import 'package:affinity/servizi/indirizzo_server.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(() => avvisoSolaLettura.value = null);
  testWidgets(
      '503 specifico mostra il testo, non blocca il gioco e non ripete la scrittura',
      (t) async {
    var richieste = 0;
    var tocchi = 0;
    final s = ServerGioco(
        base: 'https://example.org',
        client: MockClient((_) async {
          richieste++;
          return http.Response.bytes(
              utf8.encode('{"solaLettura":true,"errore":"Attività sospesa"}'),
              503);
        }));
    await t.pumpWidget(MaterialApp(
        home: Manutenzione(
            child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => tocchi++,
                child: const Text('Offline')))));
    expect((await s.post('/test', {})).statusCode, 503);
    await t.pump();
    expect(find.text('Attività sospesa'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(manutenzione.value, isNull);
    await t.tapAt(t.getCenter(find.text('Attività sospesa')));
    await t.pump(const Duration(seconds: 5));
    expect(tocchi, 1);
    expect(find.text('Attività sospesa'), findsNothing);
    expect(richieste, 1);
  });
  test('Spenta, risposta ordinaria, errore generico o malformato', () async {
    for (final (stato, corpo) in [
      (503, '{"solaLettura":false,"errore":"x"}'),
      (503, '{"attivo":false,"solaLettura":true,"errore":"x"}'),
      (200, '{"solaLettura":true,"errore":"x"}'),
      (503, '{"errore":"x"}'),
      (503, '{'),
      (503, '{"solaLettura":true,"errore":" "}')
    ]) {
      final s = ServerGioco(
          base: 'https://example.org',
          client: MockClient((_) async => http.Response(corpo, stato)));
      await s.get('/test');
      expect(avvisoSolaLettura.value, isNull);
    }
  });
}
