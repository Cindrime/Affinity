import 'package:affinity/schermate/amici.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

http.Response amiciDiProva() => http.Response('{"codice":"AFF-TEST","amici":[{"nick":"test","livello":2,"elo":1000}]}', 200);

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Amici $lingua, errore e recupero', (t) async {
      var n = 0;
      await apriVista(t, lingua, (g) => SchermataAmici(gioco: g), (req) async {
        if (!req.url.path.endsWith('/amici')) return http.Response('{}', 200);
        if (++n == 1) return http.Response('{"errore":"503"}', 503);
        return amiciDiProva();
      }, registrato: true);
      await t.tap(find.text(tr('Riprova')).first);
      await t.pumpAndSettle();
      expect(n, 2);
      final profilo = find.text('@test ›');
      await t.scrollUntilVisible(profilo, 160,
        scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
      await t.pump();
      final comando = find.ancestor(of: profilo, matching: find.byType(GestureDetector)).first;
      expect(t.getSize(comando).height, greaterThanOrEqualTo(44));
      expect(t.getSemantics(profilo).getSemanticsData().label, contains('@test'));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
