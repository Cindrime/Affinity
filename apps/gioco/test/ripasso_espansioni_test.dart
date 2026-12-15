import 'package:affinity/schermate/espansioni.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final vuoto in [true, false]) {
    testWidgets('Espansioni, catalogo vuoto $vuoto dopo errore', (t) async {
      var n = 0;
      await apriVista(t, vuoto ? 'fr' : 'de', (g) => SafeArea(child: ListView(
        padding: const EdgeInsets.all(16), children: [EspansioniNegozio(gioco: g)])), (req) async {
        if (!req.url.path.endsWith('/espansioni')) return http.Response('{}', 200);
        if (++n == 1) return http.Response('{}', 503);
        return http.Response(vuoto ? '{"pacchetti":[]}' :
          '{"pacchetti":[{"titolo":"Test Test Test","id":"test","taglia":"piccolo","possiede":true,"racconto":{},"numeroEnigmi":10}]}', 200);
      }, registrato: true);
      await t.tap(find.text(tr('{errore} Riprova', {'errore':tr('Catalogo non disponibile.')})));
      await t.pumpAndSettle();
      expect(n, 2);
      if (vuoto) {
        expect(find.text(tr('Nuovi universi in preparazione')), findsOneWidget);
      } else {
        final titolo = find.text('Test Test Test');
        expect(t.getSemantics(titolo).getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        expect(find.text(tr('piccolo').toUpperCase()), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
