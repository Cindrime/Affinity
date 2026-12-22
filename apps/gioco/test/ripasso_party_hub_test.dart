import 'package:affinity/schermate/party_hub.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('party_hub offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataPartyHub(gioco: g),
          (req) async => http.Response('{}', 503));
      final locale = find.text(tr('Prepara la partita'));
      await t.scrollUntilVisible(locale, 120);
      await t.ensureVisible(locale);
      await t.pumpAndSettle();
      await t.tap(locale);
      await t.pumpAndSettle();
      expect(find.text(tr('Party')), findsOneWidget);
      await t.tap(find.byTooltip(tr('Indietro')).first);
      await t.pumpAndSettle();
      final online = find.text(tr('Ognuno dal suo telefono'));
      await t.scrollUntilVisible(online, 120);
      await t.pumpAndSettle();
      expect(online.hitTestable(), findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
