import 'package:affinity/schermate/tutorial.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Tutorial senza catalogo', (t) async {
    await apriVista(t, 'fr', (g) {
      g.catalogo.base.clear();
      g.catalogo.extra.clear();
      return SchermataTutorial(gioco: g);
    }, (req) async => http.Response('{}', 503));
    expect(find.text(tr('Catalogo non disponibile.')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
  for (final lingua in ['de', 'fr']) {
    testWidgets('tutorial offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataTutorial(gioco: g),
          (req) async => http.Response('{}', 503));
      final prova = find.text(tr('Proviamo!'));
      await t.tap(prova);
      await t.pumpAndSettle();
      expect(find.text(tr('Scrivi una parola…')), findsOneWidget);
      expect(find.text(tr('Salta')).hitTestable(), findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
