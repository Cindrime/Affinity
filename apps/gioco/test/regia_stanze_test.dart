import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('2v2 distingue contributi precisi e vecchi valori arrotondati',
      (t) async {
    await apriVista(
        t,
        'it',
        (g) => SchermataStanze(gioco: g, prova: const {
              'modo': '2v2',
              'round': 0,
              'finito': true,
              'vince': '-',
              'giocatori': [
                {'nick': 'Lyra', 'io': true, 'punti': 0, 'squadra': 'A'},
                {'nick': 'Vega', 'punti': 0, 'squadra': 'B'},
              ],
              'esiti': [
                {
                  'round': 0,
                  'A': 259,
                  'B': 259,
                  'vince': '-',
                  'righe': [
                    {
                      'nick': 'Lyra',
                      'squadra': 'A',
                      'valore': 129,
                      'contributo': 129.4
                    },
                    {
                      'nick': 'Mira',
                      'squadra': 'A',
                      'valore': 129,
                      'contributo': 129.3
                    },
                    {'nick': 'Vega', 'squadra': 'B', 'valore': 129},
                    {'nick': 'Altair', 'squadra': 'B', 'valore': 129},
                  ]
                }
              ],
            }),
        (_) async => http.Response('{}', 503));
    await t.scrollUntilVisible(find.text('129,40 pt'), 80,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('129,30 pt'), findsOneWidget);
    expect(find.text('≈ 129 pt'), findsNWidgets(2));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Contributo e urgenza restano leggibili anche nella squadra B in Eco',
      (t) async {
    final prima = GraficaVfx.qualita.value;
    GraficaVfx.qualita.value = QualitaVfx.eco;
    addTearDown(() => GraficaVfx.qualita.value = prima);
    await t.pumpWidget(const MaterialApp(
        home: Scaffold(
      body: SizedBox(
          width: 290,
          child: BarraStanza(round: 1, stanza: {
            'modo': '2v2',
            'round': 1,
            'resta': 4,
            'giocatori': [
              {'nick': 'io', 'io': true, 'squadra': 'B'},
              {'nick': 'a', 'squadra': 'A', 'best': 50},
              {'nick': 'b', 'squadra': 'B', 'best': 76},
              {'nick': 'c', 'squadra': 'A', 'uscito': true},
            ],
          })),
    )));
    expect(
        t.widget<Icon>(find.byIcon(Icons.group_rounded)).color, isNot(kCiano));
    expect(find.bySemanticsLabel(RegExp('Tempo rimasto: 4 s')), findsOneWidget);
    for (final v in [0.4, 0.5, 0.76, 0.0]) {
      expect(
          find.byWidgetPredicate(
              (w) => w is FractionallySizedBox && w.widthFactor == v),
          findsOneWidget);
    }
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Battaglia confronta gli accrediti del round senza alterare la graduatoria',
      (t) async {
    await apriVista(
        t,
        'it',
        (g) => SchermataStanze(gioco: g, prova: const {
              'modo': 'battaglia',
              'round': 2,
              'finito': true,
              'vince': 'Lyra',
              'giocatori': [
                {'nick': 'Lyra', 'io': true, 'punti': 18},
                {'nick': 'Vega', 'punti': 16},
                {'nick': 'Mira', 'punti': 14},
              ],
              'esiti': [
                {'round': 0, 'righe': []},
                {
                  'round': 1,
                  'righe': [
                    {'nick': 'Lyra', 'punti': 10, 'valore': 108},
                    {'nick': 'Mira', 'punti': 8, 'valore': 95},
                    {'nick': 'Vega', 'punti': 6, 'valore': 80},
                  ]
                },
              ],
            }),
        (_) async => http.Response('{}', 503));
    await t.scrollUntilVisible(find.textContaining('· TU'), 80,
        scrollable: find.byType(Scrollable).first);
    expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('2 → 1')), findsWidgets);
    await t.scrollUntilVisible(find.byIcon(Icons.arrow_downward_rounded), 60,
        scrollable: find.byType(Scrollable).first);
    expect(find.byIcon(Icons.arrow_downward_rounded), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('1 → 2')), findsWidgets);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
