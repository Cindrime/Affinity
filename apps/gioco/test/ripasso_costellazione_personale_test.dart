import 'package:affinity/schermate/costellazione_personale.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['vuoto', 'archivio', 'risolto']) {
    testWidgets('Costellazione offline $stato', (t) async {
      final g = await apriVista(t, stato == 'archivio' ? 'fr' : 'de', (g) {
        if (stato == 'archivio') g.progressi.risolti.add('test-assente');
        if (stato == 'risolto') g.progressi.risolti.add(g.catalogo.tutti.first.id);
        return CostellazionePersonale(gioco: g);
      }, (req) async => http.Response('{}', 503));
      expect(t.getSize(find.byTooltip(tr('Indietro'))).height, greaterThanOrEqualTo(44));
      if (stato == 'vuoto') {
        expect(find.text(tr('Risolvi il primo enigma per accendere una stella.')), findsOneWidget);
      } else {
        if (stato == 'archivio') expect(find.text(tr('Archivio')), findsOneWidget);
        await t.tap(find.text(trN(1, '{n} stella', '{n} stelle')));
        await t.pumpAndSettle();
        expect(find.text(stato == 'archivio' ? tr('Scoperta archiviata') : g.catalogo.tutti.first.parola), findsOneWidget);
        expect(find.text(g.catalogo.tutti.last.parola), findsNothing);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
