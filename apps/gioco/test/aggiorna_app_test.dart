import 'dart:convert';
import 'package:affinity/schermate/aggiorna_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<AvvisoVersione?> prova(String? v,
          {bool attivo = true, bool aggiorna = true, int stato = 200, Object? obbligatoria}) =>
      controllaAggiornamento(
          (via) async => (
                stato: stato,
                dati: utf8.encode(jsonEncode({
                  'version': 1,
                  if (obbligatoria != null) 'obbligatoria': obbligatoria,
                  'attivo': attivo,
                  'aggiorna': aggiorna,
                  'minima': '1.10.0',
                  'testi': {'pt-BR': 'ação'}
                }))
              ),
          v,
          'pt');
  test(
      'Confronto numerico sotto, alla soglia e sopra anche con risposta incoerente',
      () async {
    expect(await prova('1.9.9'), (testo: 'ação', obbligatoria: false));
    for (final v in ['1.10.0', '1.10.1', '2.0.0', '1.2', null]) {
      expect(await prova(v), isNull);
    }
  });
  test('Spento, nessun aggiornamento, errore o rete assente lasciano entrare',
      () async {
    expect(await prova('1.0.0', attivo: false), isNull);
    expect(await prova('1.0.0', aggiorna: false), isNull);
    for (final n in [204, 404, 503]) {
      expect(await prova('1.0.0', stato: n), isNull);
    }
    expect(
        await controllaAggiornamento(
            (_) async => throw Exception(), '1.0.0', 'it'),
        isNull);
  });
  testWidgets('Solo true esplicito nasconde Continua sotto la soglia', (t) async {
    for (final flag in [true, false, 'true', null]) {
      final avviso = (await prova('1.9.9', obbligatoria: flag))!;
      await t.pumpWidget(MaterialApp(home: AggiornaApp(
        testo: avviso.testo, obbligatoria: avviso.obbligatoria, continua: () {},
      )));
      expect(find.text('ação'), findsOneWidget);
      expect(find.text('Continua'), flag == true ? findsNothing : findsOneWidget);
    }
    expect(await prova('1.10.0', obbligatoria: true), isNull);
    expect(await prova('1.0.0', obbligatoria: true, stato: 503), isNull);
  });
  testWidgets('Lo store non disponibile non impedisce di continuare',
      (t) async {
    var entrato = false;
    await t.pumpWidget(MaterialApp(
        home: AggiornaApp(
            testo: 'X',
            continua: () {
              entrato = true;
            },
            apri: () async => throw Exception())));
    await t.tap(find.text('X'));
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    await t.tap(find.text('Continua'));
    expect(entrato, isTrue);
  });
}
