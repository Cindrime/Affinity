import 'package:affinity/schermate/rivali.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('rivali offline $lingua', (t) async {
      var richieste = 0;
      await apriVista(t, lingua, (g) => SafeArea(child: DefaultTextStyle(
          style: const TextStyle(fontSize: 14), child: RivaliClassica(gioco: g))),
          (req) async => req.url.path.endsWith('/rivali-circuito') && ++richieste > 1
              ? http.Response('{"rivali":[],"ok":true}', 200)
              : http.Response('{}', 503), registrato: true);
      await t.pumpAndSettle();
      await t.tap(find.text(tr('Riprova')));
      await t.pumpAndSettle();
      expect(richieste, 2);
      expect(find.text(tr('Nessun bot attivo.')), findsOneWidget);
      expect(find.text(tr('Il primo risultato apparirà al termine della prossima sfida.')), findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
