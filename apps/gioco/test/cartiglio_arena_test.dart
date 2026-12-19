import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/cartiglio_arena.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final (modo, totale, arte) in [
    ('2v2', 3, 'lanterne'),
    ('battaglia', 5, 'arena'),
  ]) {
    testWidgets('Stanza $modo, codice e turno sincronizzati a testo grande',
        (t) async {
      await apriVista(
          t,
          'it',
          (g) => SchermataStanze(gioco: g, prova: {
                'modo': modo,
                'codice': '00483',
                'round': 1,
                'totale': totale,
                'attesa': 4,
                'giocatori': [
                  {'nick': 'Vega', 'squadra': 'A', 'punti': 1, 'io': true},
                  {'nick': 'Lyra', 'squadra': 'B', 'punti': 0},
                ],
              }),
          (_) async => http.Response('{}', 503));
      final scheda = t.widget<CartiglioArena>(find.byType(CartiglioArena));
      expect(scheda.arte, arte);
      expect(scheda.turno, 1);
      expect(scheda.totale, totale);
      expect(find.textContaining('Enigma 2 di $totale'), findsOneWidget);
      final codice = find.text('Codice 00483');
      expect(codice.hitTestable(), findsOneWidget);
      expect(t.widget<Text>(codice).style!.fontFeatures,
          contains(const FontFeature.liningFigures()));
      expect(t.widget<Cosmo>(find.byType(Cosmo)).sfondoAnimato, isFalse);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
