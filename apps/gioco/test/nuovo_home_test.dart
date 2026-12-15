import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/orbi.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Primo Solo dalla Home in $lingua', (t) async {
      final g = await apriVista(t, lingua, (g) => SchermataHome(gioco: g),
          (req) async => http.Response('{}', 503));
      final primo = g.prossimoSolo!;
      final orbe = find.byType(OrbGioca);
      expect(t.widget<OrbGioca>(orbe).titolo, tr('Gioca in Solo').toUpperCase());
      expect(t.widget<OrbGioca>(orbe).sotto,
          tr('ENIGMA {numero} DI {totale}', {'numero': 1, 'totale': g.catalogo.solo.length}));
      await t.ensureVisible(orbe);
      await t.pump();
      await t.tap(orbe);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final pagina = t.widget<SchermataPartita>(find.byType(SchermataPartita));
      expect(pagina.percorsoSolo, isTrue);
      expect(pagina.enigma.id, primo.id);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
