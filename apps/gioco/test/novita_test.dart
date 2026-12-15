import 'dart:convert';
import 'package:affinity/servizi/novita.dart';
import 'package:affinity/schermate/novita.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Versione installata, lingua e limite di cinque in ordine', () async {
    String? via;
    final voci = await leggiNovita((p) async {
      via = p;
      return (
        stato: 200,
        dati: utf8.encode(jsonEncode({
          'novita': [
            {
              'versione': '1.0.0',
              'testi': {'pt-BR': 'x'}
            },
            {
              'versione': '1.2.3',
              'testi': {'it': 'y'}
            },
            for (int i = 0; i < 6; i++)
              {
                'versione': '1.2.3',
                'testi': {'pt-BR': 'ação $i'}
              },
          ]
        }))
      );
    }, '1.2.3', 'pt');
    expect(via, '/api/novita?versione=1.2.3');
    expect(voci, List.generate(5, (i) => 'ação $i'));
  });
  test('Spenta, errore e versione assente non producono voci', () async {
    for (final (stato, corpo) in [
      (200, '{"novita":[]}'),
      (200, '{"attivo":false,"novita":[{"versione":"1","testi":{"it":"x"}}]}'),
      (200, '{'),
      (404, ''),
      (204, ''),
      (503, '')
    ]) {
      expect(
          await leggiNovita(
              (_) async => (stato: stato, dati: utf8.encode(corpo)), '1', 'it'),
          isEmpty);
    }
    expect(
        await leggiNovita((_) async => throw Exception(), '1', 'it'), isEmpty);
    var chiamata = false;
    await leggiNovita((_) async {
      chiamata = true;
      throw Exception();
    }, null, 'it');
    expect(chiamata, isFalse);
  });
  testWidgets('Elenco leggibile su schermo stretto', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t
        .pumpWidget(MaterialApp(home: SchermataNovita(voci: ['É' * 200, 'B'])));
    expect(find.text('É' * 200), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
