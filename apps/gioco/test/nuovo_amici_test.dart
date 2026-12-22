import 'package:affinity/schermate/amici.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'ripasso_amici_a_test.dart' show amiciDiProva;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Aggiungi senza codice in $lingua', (t) async {
      var invii = 0;
      await apriVista(t, lingua, (g) => SchermataAmici(gioco: g), (req) async {
        if (req.url.path.endsWith('/amico-aggiungi')) invii++;
        return req.url.path.endsWith('/amici') ? amiciDiProva() : http.Response('{}', 200);
      }, registrato: true);
      final aggiungi = find.text(tr('Aggiungi'));
      await t.scrollUntilVisible(aggiungi, 120, scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
      await t.ensureVisible(aggiungi);
      await t.pump();
      await t.tap(aggiungi);
      await t.pumpAndSettle();
      final errore = find.text(tr('Inserisci un codice AFF-… o un @nickname.'));
      expect(errore, findsOneWidget);
      await t.enterText(find.byType(EditableText).first, '@test');
      await t.pumpAndSettle();
      expect(errore, findsNothing);
      expect(invii, 0);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 21));
    });
  }
}
