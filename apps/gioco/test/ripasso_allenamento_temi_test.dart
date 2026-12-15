import 'package:affinity/schermate/allenamento_temi.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['vuoto', 'dati', 'fermi']) {
    testWidgets('Temi offline $stato', (t) async {
      await apriVista(t, stato == 'dati' ? 'de' : 'fr', (g) {
        if (stato == 'vuoto') {
          g.catalogo.base.clear();
          g.catalogo.extra.clear();
        }
        if (stato == 'fermi') g.catalogoFermi.addAll(g.catalogo.liberi.map((e) => e.id));
        return SchermataAllenamento(gioco: g);
      }, (req) async => http.Response('{}', 503));
      final cambia = find.text(tr('Cambia tema'));
      if (stato == 'dati') {
        await t.scrollUntilVisible(cambia, 150);
        await t.pumpAndSettle();
        await t.tap(cambia);
        await t.pumpAndSettle();
        expect(find.byType(Wrap), findsWidgets);
        await t.scrollUntilVisible(find.byType(BarraAllenamento), -140);
        expect(find.byType(BarraAllenamento), findsOneWidget);
      } else {
        expect(find.text(tr('Gioca ancora qualche partita: poi capisco in che tema allenarti.')), findsOneWidget);
        expect(cambia, findsNothing);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
