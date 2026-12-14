import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/collezione.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final codice in [200, 204, 503]) {
    testWidgets('Negozio, reparti con servizi $codice', (t) async {
      await apriVista(t, codice == 204 ? 'fr' : 'de',
          (g) => SchermataNegozio(gioco: g),
          (req) async => http.Response(codice == 204 ? '' : '{}', codice),
          registrato: codice != 204);
      for (final nome in ['Aiuti', 'Aspetto', 'Vetrina']) {
        final reparto = find.text(tr(nome)).first;
        await t.ensureVisible(reparto);
        await t.pump();
        await t.tap(reparto);
        await t.pump(const Duration(seconds: 1));
        expect(find.byKey(PageStorageKey(['Vetrina', 'Aiuti', 'Aspetto'].indexOf(nome))), findsOneWidget);
        if (nome == 'Aspetto') {
          final orbe = SkinOrbe.tutte.first;
          final testo = find.text(orbe.nome).first;
          await t.ensureVisible(testo);
          await t.pump();
          final scheda = t.getSemantics(testo).getSemanticsData();
          expect(scheda.label, contains(tr('In uso')));
          expect(scheda.hasAction(SemanticsAction.tap), isTrue);
          expect(scheda.rect.height, greaterThanOrEqualTo(44));
        }
        expect(t.getRect(reparto).top, greaterThanOrEqualTo(24));
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
