import 'package:affinity/schermate/archivio_daily.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['locale', 'vuoto', 'errore']) {
    testWidgets('Archivio Daily $stato', (t) async {
      var n = 0;
      await apriVista(t, stato == 'locale' ? 'fr' : 'de', (g) {
        if (stato == 'vuoto') {
          g.catalogo.ordineDaily.clear();
          g.catalogo.base.clear();
        }
        return SchermataArchivioDaily(gioco: g);
      }, (req) async {
        if (!req.url.path.endsWith('/daily/archivio')) return http.Response('{}', 503);
        n++;
        return stato == 'locale' ? http.Response('{"giorni":[]}', 200) : http.Response('{}', 503);
      });
      final voce = find.text(tr(stato == 'vuoto' ? 'Riprova' : 'Da recuperare')).first;
      await t.scrollUntilVisible(voce, 120);
      await t.pumpAndSettle();
      expect(t.getRect(voce).bottom, lessThanOrEqualTo(552));
      if (stato == 'vuoto') {
        await t.tap(voce);
        await t.pumpAndSettle();
        expect(n, 2);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
