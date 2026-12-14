import 'package:affinity/schermate/online.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final (lingua, nome) in [('de', 'Teilnehmer'), ('fr', 'participants')]) {
    testWidgets('Posti nel torneo Party in $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataTorneo(gioco: g, soloParty: true),
          (_) async => http.Response('{"capienze":[4,8]}', 200), registrato: true);
      final posti = find.text('8 $nome');
      await t.ensureVisible(posti);
      await t.pump();
      await t.tap(posti);
      await t.pumpAndSettle();
      await t.tap(find.text('4 $nome').last);
      await t.pumpAndSettle();
      expect(find.text('4 $nome'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 15));
    });
  }
}
