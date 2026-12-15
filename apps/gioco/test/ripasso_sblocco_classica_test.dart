import 'package:affinity/schermate/sblocco_classica.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('sblocco_classica offline $lingua', (t) async {
      var uscite = 0;
      await apriVista(t, lingua, (g) => SbloccoClassica(
          parole: lingua == 'fr' ? const [] : [g.catalogo.base.first.parola],
          onHome: () => uscite++, onRiepilogo: () {}, onCerca: () {}),
          (req) async => http.Response('{}', 503));
      expect(find.text(tr('Salta animazione')), findsNothing);
      expect(find.text(tr('Cerca un avversario')), findsOneWidget);
      final home = find.text(tr('Torna alla Home'));
      await t.ensureVisible(home);
      await t.pump();
      await t.tap(home);
      expect(uscite, 1);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
