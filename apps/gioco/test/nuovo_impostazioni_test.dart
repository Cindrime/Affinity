import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Annulla scelta della lingua in $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataImpostazioni(gioco: g),
          (_) async => http.Response('{}', 503));
      await t.tap(find.text(tr('Lingua')));
      await t.pumpAndSettle();
      final chiudi = find.byTooltip(tr('Chiudi'));
      expect(t.getSize(chiudi).shortestSide, greaterThanOrEqualTo(44));
      await t.tap(chiudi);
      await t.pumpAndSettle();
      expect(chiudi, findsNothing);
      expect(find.byType(SchermataImpostazioni), findsOneWidget);
      expect(Lingua.codice.value, lingua);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
