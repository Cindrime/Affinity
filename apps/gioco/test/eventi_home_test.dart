import 'dart:convert';
import 'package:affinity/servizi/eventi.dart';
import 'package:affinity/widget/striscia_eventi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ora = DateTime.utc(2026, 12, 13, 23);
  final evento = {
    'nome': {'pt-BR': 'ação'},
    'dal': '2026-12-14',
    'al': '2026-12-14',
    'attivo': true,
    'id': 'a'
  };
  test('Estremi inclusi a Roma, nella lingua del dispositivo', () async {
    final dati = utf8.encode(jsonEncode({
      'versione': 1,
      'eventi': [
        evento,
        {...evento, 'attivo': false},
        {...evento, 'al': '2026-02-31'},
        {
          ...evento,
          'nome': {'it': 'A'}
        },
      ]
    }));
    Future<List<EventoHome>> leggi(DateTime d) =>
        eventiAttivi((_) async => (stato: 200, dati: dati), 'pt', d);
    expect((await leggi(ora)).single.titolo, 'ação');
    expect(await leggi(ora.subtract(const Duration(seconds: 1))), isEmpty);
    expect(await leggi(ora.add(const Duration(days: 1))), isEmpty);
  });
  test('Nessuna striscia se spenta o non disponibile', () async {
    for (final n in [200, 204, 404, 503]) {
      expect(
          await eventiAttivi(
              (_) async => (
                    stato: n,
                    dati: utf8.encode(jsonEncode({
                      'attivo': false,
                      'versione': 1,
                      'eventi': [evento]
                    }))
                  ),
              'pt',
              ora),
          isEmpty);
    }
    expect(
        await eventiAttivi((_) async => throw Exception(), 'it', ora), isEmpty);
  });
  testWidgets('Titoli lunghi su telefono stretto',
      (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 280,
                child: MediaQuery(
                    data: const MediaQueryData(
                        textScaler: TextScaler.linear(1.3)),
                    child: StrisciaEventi([
                      for (final id in ['a', 'b'])
                        (
                          id: id,
                          titolo: id * 60,
                          fine: ora,
                          descrizione: null,
                          modo: id == 'a' ? 'Solo' : null,
                          premio: null
                        )
                    ]))))));
    final titolo = t.widget<Text>(find.text('a' * 60));
    expect(titolo.maxLines, 2);
    expect(titolo.overflow, TextOverflow.ellipsis);
    expect(find.textContaining('Solo · '), findsOneWidget);
    expect(find.text('null'), findsNothing);
    // le righe Celestial stanno una sotto l'altra: la seconda si legge senza scorrere di lato
    expect(t.getTopLeft(find.text('b' * 60)).dy, greaterThan(t.getTopLeft(find.text('a' * 60)).dy));
    expect(t.getTopLeft(find.text('b' * 60)).dx, lessThan(100));
    expect(t.takeException(), isNull);
  });
}
