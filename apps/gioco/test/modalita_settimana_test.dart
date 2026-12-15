import 'package:affinity/schermate/modalita_hub.dart' show evidenziaCarta;
import 'package:flutter/widgets.dart';
import 'dart:convert';
import 'package:affinity/servizi/modalita_settimana.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Le quattro carte usano il campo modalita del server', () async {
    for (final id in ['daily', 'detective', 'solo', 'party']) {
      String? via;
      final scelta = await modalitaSettimana((p) async {
        via = p;
        return (
          stato: 200,
          dati: utf8.encode(jsonEncode({
            'attivo': true,
            'version': 1,
            'modalita': id,
            'testo': 'É',
            'lingua': 'fr',
          }))
        );
      }, 'fr');
      expect(via, '/api/modalita-settimana?lingua=fr');
      expect(scelta, (id: id, testo: 'É'));
    }
  });
  test('Carta invariata se la risposta è spenta, sconosciuta o errata',
      () async {
    for (final (stato, corpo) in [
      (200, '{"version":1,"attivo":false,"modalita":"daily","testo":"x"}'),
      (200, '{"version":1,"attivo":true,"modalita":"altro","testo":"x"}'),
      (200, '{"version":1,"attivo":true,"modalita":"solo","testo":" "}'),
      (404, ''),
      (204, ''),
      (500, ''),
    ]) {
      expect(
          await modalitaSettimana(
              (_) async => (stato: stato, dati: utf8.encode(corpo)), 'de'),
          isNull);
    }
    expect(
        await modalitaSettimana((_) async => throw Exception(), 'it'), isNull);
  });

  testWidgets(
      'La dicitura lunga non allarga la carta e compare solo su quella scelta',
      (tester) async {
    const scelta = (id: 'detective', testo: 'ÉÉÉÉÉÉÉÉÉÉÉÉÉÉÉÉ');
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Center(
                child: Row(children: [
              for (final id in ['daily', 'detective'])
                evidenziaCarta(
                    scelta, id, const SizedBox(width: 96, height: 80),
                    larghezza: 96),
            ])))));
    expect(find.text(scelta.testo), findsOneWidget);
    expect(
        tester.getSize(find.text(scelta.testo)).width, lessThanOrEqualTo(96));
    expect(tester.takeException(), isNull);
  });
}
