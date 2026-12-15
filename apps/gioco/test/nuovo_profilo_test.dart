import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Ospite, accesso esplicito dal profilo in $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataProfilo(gioco: g),
          (_) async => http.Response('{}', 200));
      final ingresso = find.text(tr('Accedi o crea account'));
      await t.ensureVisible(ingresso);
      await t.pump();
      await t.tap(ingresso);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(SchermataBenvenuto), findsOneWidget);
      expect(find.byType(SchermataProfilo), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
