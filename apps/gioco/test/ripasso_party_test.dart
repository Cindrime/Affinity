import 'package:affinity/schermate/party.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('party offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataParty(gioco: g),
          (req) async => http.Response('{}', 503));
      final aggiungi = find.text(tr('Aggiungi giocatore'));
      await t.scrollUntilVisible(aggiungi, 160, scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      await t.tap(aggiungi);
      await t.pumpAndSettle();
      final rimuovi = find.byTooltip(tr('Rimuovi giocatore'));
      expect(rimuovi, findsNWidgets(3));
      await t.ensureVisible(rimuovi.last);
      await t.pumpAndSettle();
      await t.tap(rimuovi.last);
      await t.pumpAndSettle();
      expect(rimuovi, findsNothing);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
