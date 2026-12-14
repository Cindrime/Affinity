import 'dart:async';
import 'dart:convert';
import 'package:affinity/servizi/consigli.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('Ruota solo i testi disponibili nella lingua corrente', () async {
    Future<String?> leggi(String lingua) =>
        consiglioAvvio(lingua, get: (via) async {
          expect(Uri.parse(via).path, '/api/consigli-caricamento');
          return (
            stato: 200,
            dati: utf8.encode(
                '{"consigli":[{"it":" x ","pt-BR":"ç"},null,{"it":" "},{"it":"y"}]}')
          );
        });
    expect(await leggi('it'), 'x');
    expect(await leggi('pt'), 'ç');
    expect(await leggi('en'), isNull);
    expect(await leggi('it'), 'y');
    expect(await leggi('it'), 'x');
  });
  test('Spento, vuoto, errore o rete assente', () async {
    for (final (stato, corpo) in [
      (200, '{"attivo":false,"consigli":[{"it":"x"}]}'),
      (200, '{"consigli":[]}'),
      (200, '{'),
      (404, ''),
      (204, ''),
      (503, '{}')
    ]) {
      expect(
          await consiglioAvvio('it',
              get: (_) async => (stato: stato, dati: utf8.encode(corpo))),
          isNull);
    }
    expect(await consiglioAvvio('it', get: (_) async => throw Exception()),
        isNull);
  });
  testWidgets('Smette di attendere dopo due secondi', (tester) async {
    final attesa = Completer<({int stato, List<int> dati})>();
    final risultato = consiglioAvvio('it', get: (_) => attesa.future);
    await tester.pump(const Duration(seconds: 2));
    expect(await risultato, isNull);
  });
}
