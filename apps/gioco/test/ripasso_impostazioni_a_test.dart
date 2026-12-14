import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Impostazioni $lingua, lingua selezionata senza rete', (t) async {
      await apriVista(t, lingua, (g) => SchermataImpostazioni(gioco: g),
          (req) async => http.Response('{}', 503));
      final indietro = find.byTooltip(tr('Indietro'));
      expect(t.getSize(indietro).height, greaterThanOrEqualTo(44));
      await t.tap(find.text(tr('Lingua')));
      await t.pumpAndSettle();
      final attuale = find.text(Lingua.nomi[lingua]!).last;
      await t.ensureVisible(attuale);
      await t.pump();
      expect(t.getSemantics(attuale).getSemanticsData().flagsCollection.isSelected.name, 'isTrue');
      await t.tap(attuale);
      await t.pumpAndSettle();
      expect(Lingua.codice.value, lingua);
      expect(find.text(tr('Lingua')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
