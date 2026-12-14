import 'package:affinity/schermate/stagione.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/stagioni.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final ritirato in [false, true]) {
    testWidgets('Invito al ritiro, premio già preso $ritirato', (t) async {
      await apriVista(t, ritirato ? 'fr' : 'de', (g) {
        Stagioni.assicura(g.progressi);
        g.progressi.stagionePS = Stagioni.puntiPerLivello;
        if (ritirato) g.progressi.stagioneRitirati.add(1);
        return SchermataStagione(gioco: g);
      }, (_) async => http.Response('{}', 200));
      final lista = find.descendant(of: find.byType(ListView).first,
          matching: find.byType(Scrollable)).first;
      await t.scrollUntilVisible(find.byType(GridView), 130, scrollable: lista);
      await t.pumpAndSettle();
      final invito = find.text(tr('Tocca un livello dorato per ritirare il premio.'));
      if (!ritirato) {
        await t.scrollUntilVisible(invito, -80, scrollable: lista);
        await t.pumpAndSettle();
      }
      expect(invito, ritirato ? findsNothing : findsOneWidget);
      final primo = find.descendant(of: find.byType(GridView), matching: find.text('1'));
      expect(t.getSemantics(primo).getSemanticsData().hint, ritirato ? '' : tr('Ritira'));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
