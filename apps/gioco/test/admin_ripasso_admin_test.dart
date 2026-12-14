import 'package:affinity/schermate/admin.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['it', 'fr']) {
    testWidgets('admin offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataAdmin(gioco: g,
          numeriniProva: lingua == 'it' ? const {'enigmi': 2} : null),
          (req) async => http.Response('{}', 503));
      await t.pumpAndSettle();
      if (lingua == 'fr') {
        expect(find.text('Riprova'), findsOneWidget);
        await t.ensureVisible(find.text('Riprova'));
        await t.pump();
        await t.tap(find.text('Riprova'));
        await t.pumpAndSettle();
        expect(find.text('Riprova'), findsOneWidget);
      } else {
        expect(find.textContaining('2 enigmi da decidere'), findsOneWidget);
        final cerca = find.byType(EditableText);
        await t.scrollUntilVisible(cerca, 110, scrollable: find.byType(Scrollable).first);
        await t.enterText(cerca, 'zzzzzz');
        await t.scrollUntilVisible(find.textContaining('Nessuna sezione'), 110, scrollable: find.byType(Scrollable).first);
        await t.pump();
        expect(find.textContaining('Nessuna sezione'), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
