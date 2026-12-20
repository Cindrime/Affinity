import 'dart:convert';

import 'package:affinity/schermate/modalita.dart';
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

  testWidgets('Un solo accredito, coerente tra podio e classifica', (t) async {
    await apriVista(t, 'it', (g) {
      g.account.nick = 'marta';
      return SchermataTorneoOnline(gioco: g, id: 'misto');
    }, (req) async {
      if (!req.url.path.endsWith('/torneo-stato')) {
        return http.Response('{}', 200);
      }
      return http.Response(jsonEncode({
        'torneo': {
          'id': 'misto',
          'formato': 'punteggio',
          'visibilita': 'pubblico',
          'stato': 'concluso',
          'iscritto': true,
          'posti': 4,
          'capienza': 8,
          'quota': 20,
          'montepremi': 72,
          'risultato': {
            'premiAccreditati': 37,
            'classifica': [
              {'nick': 'luca', 'posizione': 1, 'premio': 0},
              {'nick': 'paola', 'posizione': 2, 'premio': 0},
              {'nick': 'carlo', 'posizione': 3, 'premio': 0},
              {'nick': 'marta', 'posizione': 4, 'premio': 37},
            ],
          },
        },
      }), 200);
    }, registrato: true);
    expect(find.text('Premi accreditati · 37/72 monete'), findsOneWidget);
    await mostra(t, find.text('Premio accreditato · 37 monete'));
    expect(find.text('La tua posizione: 4°'), findsOneWidget);
    final tab = find.text('Classifica');
    await t.scrollUntilVisible(tab, -120, scrollable: find.byType(Scrollable).first);
    await t.pump();
    expect(find.bySemanticsLabel('Classifica'), findsOneWidget);
    await t.tap(tab.hitTestable());
    await t.pump();
    await mostra(t, find.textContaining('@marta · +37 monete'));
    expect(find.textContaining('+37 monete'), findsOneWidget);
    expect(find.textContaining('+0 monete'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Classica spiega le condizioni di sblocco della Classificata',
      (t) async {
    await apriVista(t, 'it', (g) => SchermataDuello(gioco: g, classificata: false),
        (req) async => http.Response('{}', 200), registrato: true);
    await mostra(t, find.text('Classificata · 0/10 vittorie in Classica su enigmi diversi. '
        'Rese e abbandoni non contano.'));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
