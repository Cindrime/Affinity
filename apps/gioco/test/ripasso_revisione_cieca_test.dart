import 'package:affinity/schermate/revisione_cieca.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('revisione_cieca offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => RevisioneCieca(enigma: lingua == 'fr' ? const {} : {
        'parola': g.catalogo.base.first.parola,
        'indizi': g.catalogo.base.first.indizi,
      }),
          (req) async => http.Response('{}', 503));
      if (lingua == 'fr') {
        expect(find.text(tr('Catalogo non disponibile.')), findsOneWidget);
        expect(find.byType(EditableText), findsNothing);
      } else {
        final fine = find.text(tr('Concludi e confronta'));
        await t.ensureVisible(fine);
        await t.pump();
        await t.tap(fine);
        await t.pumpAndSettle();
        expect(find.text(tr('Nessuna ipotesi registrata.')), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
