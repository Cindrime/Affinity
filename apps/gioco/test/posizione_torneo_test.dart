import 'dart:convert';

import 'package:affinity/schermate/tornei_online.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, font) in [
      ('AffinitySans', 'DMSans'),
      ('AffinitySerif', 'CormorantGaramond'),
    ]) {
      await (FontLoader(family)
            ..addFont(rootBundle.load('assets/caratteri/$font.ttf')))
          .load();
    }
  });

  Future<void> mostra(WidgetTester t, Finder testo) async {
    await t.scrollUntilVisible(testo, 120,
        scrollable: find.byType(Scrollable).first);
    await t.pump();
    expect(testo, findsOneWidget);
  }

  testWidgets(
      'Proiezione personale distinta dal premio accreditato, in Gioca e Classifica',
      (t) async {
    var concluso = false;
    await apriVista(t, 'it', (g) {
      g.account.nick = 'marta';
      return SchermataTorneoOnline(gioco: g, id: 'coppa');
    }, (req) async {
      if (!req.url.path.endsWith('/torneo-stato')) {
        return http.Response('{}', 200);
      }
      return http.Response(
          jsonEncode({
            'torneo': {
              'id': 'coppa',
              'formato': 'punteggio',
              'visibilita': 'pubblico',
              'stato': concluso ? 'concluso' : 'in_corso',
              if (concluso)
                'risultato': {
                  'classifica': [
                    {
                      'posizione': 1,
                      'nick': 'anna',
                      'punti': 110,
                      'risolti': 1,
                      'tempo': 17,
                      'premio': 52
                    },
                    {
                      'posizione': 2,
                      'nick': 'marta',
                      'punti': 110,
                      'risolti': 1,
                      'tempo': 20,
                      'premio': 20
                    },
                  ],
                },
              'iscritto': true,
              'posti': 4,
              'capienza': 8,
              'quota': 20,
              'montepremi': 72,
              'enigmiTotali': 2,
              'mio': {
                'punti': 110,
                'risolti': 1,
                'enigmi': [
                  {
                    'indice': 0,
                    'stato': 'risolto',
                    'punti': 110,
                    'soluzione': 'luna'
                  },
                  {'indice': 1, 'stato': 'da_aprire'},
                ],
                if (concluso)
                  'confronto': {
                    'posizione': 2,
                    'criterio': 'tempo',
                    'distacco': 3
                  }
                else
                  'proiezione': {
                    'posizione': 2,
                    'massimo': 220,
                    'criterio': 'tempo',
                    'distacco': 3,
                    'monete': 20
                  },
              },
            },
          }),
          200);
    }, registrato: true);
    final premio = find.text('Premio stimato · 20 monete');
    await mostra(t, premio);
    expect(find.text('Posizione provvisoria · 2'), findsOneWidget);
    expect(
        find.text('Punti e soluzioni pari · Distacco da chi ti precede · 3 s'),
        findsOneWidget);
    expect(find.text('Massimo teorico · 220 punti'), findsOneWidget);
    expect(find.textContaining('Premio accreditato'), findsNothing);
    final tab = find.text('Classifica');
    await t.scrollUntilVisible(tab, -120,
        scrollable: find.byType(Scrollable).first);
    await t.pump();
    await t.tap(tab.hitTestable());
    await t.pump();
    await mostra(t, premio);
    expect(find.text('La classifica completa arriva alla fine del torneo.'),
        findsOneWidget);
    expect(find.textContaining('Premio accreditato'), findsNothing);
    concluso = true;
    await t.pump(const Duration(seconds: 4));
    await t.pump();
    await mostra(t, find.text('1 enigma risolto · 20 s'));
    expect(find.text('1 enigma risolto · 17 s'), findsOneWidget);
    expect(premio, findsNothing);
    final gioca = find.text('Gioca');
    await t.scrollUntilVisible(gioca, -120,
        scrollable: find.byType(Scrollable).first);
    await t.pump();
    await t.tap(gioca.hitTestable());
    await t.pump();
    await mostra(t, find.text('Premio accreditato · 20 monete'));
    expect(
        find.text('Punti e soluzioni pari · Distacco da chi ti precede · 3 s'),
        findsOneWidget);
    expect(premio, findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
