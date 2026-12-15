import 'package:affinity/schermate/lega.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final vuota in [false, true]) {
    testWidgets('Lega dopo errore, vuota $vuota', (t) async {
      var n = 0;
      await apriVista(t, vuota ? 'fr' : 'de', (g) => SchermataLega(gioco: g), (req) async {
        if (!req.url.path.endsWith('/lega')) return http.Response('{}', 200);
        if (++n == 1) return http.Response('{"errore":"503"}', 503);
        return http.Response(vuota ? '{"membri":[]}' :
          '{"lega":1,"posizione":1,"membri":[{"nick":"test123456789012","io":true,"punti":123456,"partite":1234},{"nick":"test","punti":0}]}', 200);
      }, registrato: true);
      expect(find.text('503'), findsNothing);
      expect(find.text(tr('Errore del server.')), findsOneWidget);
      await t.tap(find.text(tr('Riprova')));
      await t.pumpAndSettle();
      expect(n, 2);
      if (vuota) {
        expect(find.text(tr('Gioca una partita per entrare in una lega')), findsOneWidget);
      } else {
        final nome = find.text('@test123456789012');
        await t.scrollUntilVisible(nome, 140);
        await t.pumpAndSettle();
        expect(t.getSize(nome).width, greaterThan(90));
        expect(find.text('123.456'), findsOneWidget);
        expect(t.getRect(nome).bottom, lessThanOrEqualTo(552));
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
