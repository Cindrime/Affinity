import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('stanze offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataStanze(gioco: g),
          (req) async => http.Response('{}', 503), registrato: true);
      await t.tap(find.text(tr('Entra con codice')));
      await t.pumpAndSettle();
      final campo = find.byType(EditableText);
      await t.enterText(campo, '12');
      t.view.viewInsets = const FakeViewPadding(bottom: 180);
      await t.pump();
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      final errore = find.text(tr('Il codice ha 5 cifre.'));
      expect(errore, findsOneWidget);
      await t.enterText(campo, '12345');
      await t.pump();
      expect(errore, findsNothing);
      t.view.resetViewInsets();
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
