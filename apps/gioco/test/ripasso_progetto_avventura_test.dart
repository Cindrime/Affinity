import 'package:affinity/schermate/progetto_avventura.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final testo in ['', '{"tappe":[]}', '{"test":']) {
    testWidgets('Bozza locale di ${testo.length} caratteri', (t) async {
      var invii = 0;
      await apriVista(t, testo.isEmpty ? 'fr' : 'de', (g) => SchermataProgettoAvventura(gioco: g), (req) async {
        if (req.url.path.contains('avventura-importa')) invii++;
        return http.Response('{}', 503);
      });
      final lista = find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first;
      final azione = find.text(tr('Importa come bozza da revisionare'));
      await t.scrollUntilVisible(azione, 160, scrollable: lista);
      await t.pumpAndSettle();
      final campo = find.byType(EditableText).last;
      await t.enterText(campo, testo);
      await t.pump();
      await t.ensureVisible(azione);
      await t.pumpAndSettle();
      await t.tap(azione);
      await t.pumpAndSettle();
      expect(invii, 0);
      final errore = find.text(tr(testo.endsWith('}') ? 'Mancano le tappe.' : 'Serve un oggetto JSON.'));
      await t.scrollUntilVisible(errore, -120, scrollable: lista);
      expect(errore, findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
