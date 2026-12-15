import 'package:affinity/schermate/admin.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'package:affinity/servizi/lingua.dart';
void main() {
  for (final lingua in ['it', 'fr']) {
    testWidgets('admin_studio offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataAdmin(gioco: g, dettaglio: true, schedaIniziale: 13),
          (req) async => req.url.path.endsWith('/aspetto') && lingua == 'it'
              ? http.Response('{"ok":true,"manifesto":{}}', 200)
              : http.Response('{}', 503), registrato: true);
      await t.pump(const Duration(milliseconds: 300));
      if (lingua == 'it') {
        final vuoto = find.textContaining('Ancora niente');
        await t.scrollUntilVisible(vuoto, 100, scrollable: find.byType(Scrollable).last);
        expect(vuoto, findsOneWidget);
      } else {
        expect(find.text(tr('Riprova')), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
