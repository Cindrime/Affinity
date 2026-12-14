import 'dart:convert';
import 'package:affinity/servizi/enigma_consigliato.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ora = DateTime.utc(2026, 12, 13, 23);
  test('Consiglio del nuovo giorno a Roma, senza generare un enigma', () async {
    final id = await enigmaConsigliato(
        (_) async => (
              stato: 200,
              dati: utf8.encode(
                  '{"version":1,"attivo":true,"id":"esempio","giorno":"2026-12-14"}')
            ),
        'it',
        ora);
    expect(id, 'esempio');
  });
  test('Nasconde consiglio spento, vecchio, mancante o non disponibile',
      () async {
    for (final (stato, corpo) in [
      (200, '{"version":1,"attivo":false,"id":"x","giorno":"2026-12-14"}'),
      (200, '{"version":1,"attivo":true,"id":"x","giorno":"2026-12-13"}'),
      (200, '{"version":1,"attivo":true,"id":null,"giorno":"2026-12-14"}'),
      (204, ''),
      (404, ''),
      (500, ''),
    ]) {
      expect(
          await enigmaConsigliato(
              (_) async => (stato: stato, dati: utf8.encode(corpo)), 'de', ora),
          isNull);
    }
    expect(await enigmaConsigliato((_) async => throw Exception(), 'de', ora),
        isNull);
  });
}
