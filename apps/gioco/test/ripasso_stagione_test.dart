import 'package:affinity/schermate/stagione.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final vuoto in [true, false]) {
    testWidgets('Stagione, recupero archivio vuoto $vuoto', (t) async {
      var n = 0;
      await apriVista(t, vuoto ? 'de' : 'fr', (g) => SchermataStagione(gioco: g), (req) async {
        if (!req.url.path.endsWith('/stagioni')) return http.Response('{}', 200);
        if (++n == 1) return http.Response('{}', 503);
        return http.Response(vuoto ? '{"stagioni":[],"totale":0}' :
            '{"stagioni":[{"mese":"2026-11","primi":[{"pos":1,"nick":"test","punti":100}]}],"totale":1}', 200);
      });
      final archivio = find.text(tr('Archivio'));
      expect(t.getRect(archivio).top, greaterThanOrEqualTo(24));
      final lista = find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first;
      await t.scrollUntilVisible(find.byType(GridView), 160, scrollable: lista);
      await t.pumpAndSettle();
      final livello = find.descendant(of: find.byType(GridView), matching: find.text('1'));
      await t.ensureVisible(livello);
      await t.pump();
      final scheda = find.ancestor(of: livello, matching: find.byType(GestureDetector)).first;
      expect(t.getSize(scheda).height, greaterThanOrEqualTo(44));
      expect(t.widget<GestureDetector>(scheda).onTap, isNull);
      await t.scrollUntilVisible(archivio, -160, scrollable: lista);
      await t.pumpAndSettle();
      await t.tap(archivio);
      await t.pumpAndSettle();
      await t.tap(find.text(tr('Riprova')));
      await t.pumpAndSettle();
      expect(n, 2);
      if (vuoto) {
        expect(find.text(tr('A fine stagione ritroverai qui la tua medaglia e tutti i capitoli della storia.')), findsOneWidget);
      } else {
        await t.tap(find.textContaining('2026-11'));
        await t.pumpAndSettle();
        expect(find.textContaining('@test'), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
