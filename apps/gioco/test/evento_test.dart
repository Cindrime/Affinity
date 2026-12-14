import 'dart:convert';
import 'package:affinity/schermate/evento.dart';
import 'package:affinity/servizi/eventi.dart';
import 'package:affinity/widget/striscia_eventi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<List<EventoHome>> leggi(
          {int stato = 200, bool attivo = true, String modo = 'Party'}) =>
      eventiAttivi(
          (_) async => (
                stato: stato,
                dati: utf8.encode(jsonEncode({
                  'versione': 1,
                  'attivo': attivo,
                  'eventi': [
                    {
                      'attivo': true,
                      'id': 'a',
                      'nome': {'it': 'x'},
                      'dal': '2026-03-29',
                      'al': '2026-03-29',
                      'modalita': modo,
                      'descrizione': {'it': 'xyz'},
                      'premio': 10
                    }
                  ]
                }))
              ),
          'it',
          DateTime.utc(2026, 3, 29, 12));
  test('Fine inclusa a Roma, cambio di ora e destinazioni sconosciute',
      () async {
    final e = (await leggi(modo: 'altro')).single;
    expect(e.modo, isNull);
    expect(tempoEvento(e, DateTime.utc(2026, 3, 28, 23)),
        const Duration(hours: 23));
    expect(tempoEvento(e, DateTime.utc(2026, 3, 29, 22)), Duration.zero);
    expect(await leggi(attivo: false), isEmpty);
    expect(await leggi(stato: 503), isEmpty);
  });
  testWidgets(
      'La striscia apre il dettaglio e restituisce solo la modalità indicata',
      (t) async {
    final e = (await leggi()).single;
    final attuale = (
      id: e.id,
      titolo: e.titolo,
      descrizione: e.descrizione,
      premio: e.premio,
      modo: e.modo,
      fine: DateTime.now().toUtc().add(const Duration(days: 2))
    );
    String? scelto;
    await t.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                    body: StrisciaEventi([attuale], apri: (evento) async {
                  scelto = await Navigator.push<String>(
                      context,
                      MaterialPageRoute(
                          builder: (_) => SchermataEvento(evento)));
                })))));
    await t.pumpAndSettle();
    await t.tap(find.text('x'));
    await t.pumpAndSettle();
    expect(find.text('xyz'), findsOneWidget);
    expect(find.textContaining('10'), findsWidgets);
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(scelto, 'Party');
  });
}
