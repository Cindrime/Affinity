import 'package:affinity/schermate/tornei_online.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Orario del telefono, iscritti e stato dal server su schermo stretto',
      (t) async {
    const inizio = '2026-12-31T23:45:00-03:00';
    final locale = DateTime.parse(inizio).toLocal();
    String due(int n) => n.toString().padLeft(2, '0');
    final atteso =
        '${due(locale.day)}/${due(locale.month)}/${locale.year} · ${due(locale.hour)}:${due(locale.minute)}';
    final dati = {
      'inizio': inizio,
      'tabelloni': [
        {'posti': 3},
        {'posti': 4}
      ],
      'statoTesto': 'x ' * 40
    };
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 220,
                child: MediaQuery(
                    data: const MediaQueryData(
                        textScaler: TextScaler.linear(1.3)),
                    child: DettaglioFascia(dati, mostraFuso: true))))));
    expect(find.text('Ora locale del telefono (${locale.timeZoneName})'), findsOneWidget);
    expect(find.textContaining(atteso), findsOneWidget);
    expect(find.textContaining('7 iscritti'), findsOneWidget);
    expect(find.text(('x ' * 40).trim()), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Nessuna fascia, messaggi disattivati, errore e ora malformata',
      (t) async {
    Future<void> mostra(Map dati, {bool vuota = false}) => t.pumpWidget(
        MaterialApp(home: Scaffold(body: DettaglioFascia(dati, vuota: vuota))));
    await mostra({'statoTesto': 'x'}, vuota: true);
    expect(find.text('x'), findsOneWidget);
    await mostra({}, vuota: true);
    expect(find.textContaining('fasce'), findsOneWidget);
    await mostra({'inizio': '2026-12-31T11:00:00Z'});
    expect(find.byType(Text), findsOneWidget);
    for (final valore in [
      {'attivo': false},
      {'errore': 'x'},
      {'inizio': 'errato'}
    ]) {
      await mostra(
          {'inizio': '2026-12-31T11:00:00Z', 'statoTesto': 'x', ...valore});
      expect(find.byType(Text), findsNothing);
    }
  });
}
