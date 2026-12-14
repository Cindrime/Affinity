import 'package:affinity/schermate/admin.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'package:affinity/servizi/lingua.dart';
void main() {
  for (final lingua in ['it', 'fr']) {
    testWidgets('admin_aspetto offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataAdmin(gioco: g, dettaglio: true, schedaIniziale: 13),
          (req) async => req.url.path.endsWith('/aspetto') && lingua == 'it'
              ? http.Response('{"ok":true,"registro":[]}', 200)
              : http.Response('{}', 503), registrato: true);
      final registro = find.text('Registro');
      await t.ensureVisible(registro);
      await t.pump();
      await t.tap(registro);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.pump();
      expect(find.text(lingua == 'it' ? 'Ancora nessuna modifica.' : tr('Riprova')), findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
