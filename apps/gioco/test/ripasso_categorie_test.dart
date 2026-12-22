import 'package:affinity/schermate/categorie.dart';
import 'package:affinity/servizi/categorie_nomi.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['vuoto', 'fermi', 'dati']) {
    testWidgets('Categorie offline $stato', (t) async {
      final g = await apriVista(t, stato == 'fermi' ? 'de' : 'fr', (g) {
        if (stato == 'vuoto') {
          g.catalogo.base.clear();
          g.catalogo.extra.clear();
        }
        if (stato == 'fermi') g.catalogoFermi.addAll(g.catalogo.liberi.map((e) => e.id));
        return SchermataCategorie(gioco: g);
      }, (req) async => http.Response('{}', 503));
      if (stato == 'dati') {
        final prima = g.categorie.tassonomia.keys.firstWhere((c) => g.quantiIn(c).$1 > 0);
        // la scheda può stare sotto la testata illustrata: finché non si scorre non esiste ancora
        final titolo = find.text(nomeCategoria(prima));
        await t.scrollUntilVisible(titolo, 140);
        await t.pumpAndSettle();
        await t.tap(titolo.first);
        await t.pumpAndSettle();
        final riga = find.text(tr('Tutta la categoria'));
        await t.scrollUntilVisible(riga, 120);
        await t.pumpAndSettle();
        expect(t.getRect(riga).bottom, lessThanOrEqualTo(552));
      } else {
        expect(find.text(tr('Sorprendimi')), findsNothing);
        expect(find.text(tr('Catalogo non disponibile.')), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
