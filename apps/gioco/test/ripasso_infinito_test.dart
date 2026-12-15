import 'package:affinity/schermate/infinito.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('infinito offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataInfinito(gioco: g),
          (req) async => http.Response('{}', 503));
      final campo = find.byType(EditableText);
      await t.ensureVisible(campo);
      await t.enterText(campo, '  a ');
      t.view.viewInsets = const FakeViewPadding(bottom: 220);
      await t.pump();
      await t.testTextInput.receiveAction(TextInputAction.go);
      await t.pumpAndSettle();
      final errore = find.text(tr('Scrivi un tema (almeno 3 lettere).'));
      expect(errore, findsOneWidget);
      await t.enterText(campo, tr('Il mare'));
      await t.pumpAndSettle();
      expect(errore, findsNothing);
      t.view.resetViewInsets();
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
