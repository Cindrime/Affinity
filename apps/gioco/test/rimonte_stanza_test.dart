import 'package:affinity/schermate/stanze.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final pari in [false, true]) {
    testWidgets(
        'Battaglia · il podio rispetta la graduatoria del server, pari $pari',
        (t) async {
      await apriVista(
          t,
          'it',
          (g) => SchermataStanze(gioco: g, prova: {
                'modo': 'battaglia',
                'round': 4,
                'totale': 5,
                'finito': true,
                'vince': 'alba',
                'giocatori': [
                  {'nick': 'alba', 'punti': 50, 'posto': 1},
                  {'nick': 'sole', 'punti': 35, 'posto': pari ? 2 : 3},
                  {'nick': 'luna', 'punti': 35, 'posto': 2, 'io': true},
                  {'nick': 'nube', 'punti': 38, 'uscito': true, 'posto': null}
                ],
                'esiti': [],
              }),
          (_) async => http.Response('{}', 503));
      final scroll = find.byType(Scrollable).first;
      for (final (nick, posto) in [
        ('luna', 2),
        ('sole', pari ? 2 : 3),
        ('nube', null)
      ]) {
        final riga = find.byWidgetPredicate((w) =>
            w is Container &&
            w.key is ValueKey &&
            (w.key as ValueKey).value == nick);
        await t.scrollUntilVisible(riga, 90, scrollable: scroll);
        if (posto != null) {
          expect(find.descendant(of: riga, matching: find.text('$posto')),
              findsOneWidget);
        } else {
          expect(find.descendant(of: riga, matching: find.text('4')),
              findsNothing);
        }
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
  for (final squadra in ['A', 'B']) {
    testWidgets('2v2 ultimo turno già deciso, obiettivo della squadra $squadra',
        (t) async {
      await apriVista(
          t,
          'it',
          (g) => SchermataStanze(gioco: g, prova: {
                'modo': '2v2',
                'codice': '12345',
                'round': 2,
                'totale': 3,
                'attesa': 5,
                'resta': 120,
                'finito': false,
                'giocatori': [
                  for (final i in [0, 1, 2, 3])
                    {
                      'nick': 'astro$i',
                      'punti': i.isEven ? 2 : 0,
                      'squadra': i.isEven ? 'A' : 'B',
                      'io': i == (squadra == 'A' ? 0 : 1)
                    },
                ],
                'esiti': [],
              }),
          (_) async => http.Response('{}', 503));
      await t.scrollUntilVisible(
          find.text(squadra == 'A' ? 'Difendi il 2–0' : 'Punta al 2–1'), 70,
          scrollable: find.byType(Scrollable).first);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  for (final primo in [false, true]) {
    testWidgets('Due vincitori distinti da chi arriva terzo, primo $primo',
        (t) async {
      await apriVista(
          t,
          'it',
          (g) => SchermataStanze(gioco: g, prova: {
                'modo': 'battaglia',
                'round': 4,
                'totale': 5,
                'finito': true,
                'vince': '-',
                'giocatori': [
                  {'nick': 'alba', 'punti': 50, 'posto': 1},
                  {'nick': 'sole', 'punti': 50, 'posto': 1, 'io': primo},
                  {'nick': 'luna', 'punti': 30, 'posto': 3, 'io': !primo}
                ],
                'esiti': [
                  for (final i in [3, 4])
                    {
                      'round': i,
                      'righe': [
                        {'nick': 'alba', 'punti': 10, 'valore': 92},
                        {'nick': 'sole', 'punti': 10, 'valore': 92},
                        {'nick': 'luna', 'punti': 6, 'valore': 65},
                      ]
                    }
                ],
              }),
          (_) async => http.Response('{}', 503));
      expect(
          find.text(
              primo ? 'Sei primo a pari merito!' : 'Primo posto condiviso'),
          findsOneWidget);
      await t.scrollUntilVisible(find.textContaining('@sole'), 80,
          scrollable: find.byType(Scrollable).first);
      expect(find.bySemanticsLabel('Classifica · 2 → 1'), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
