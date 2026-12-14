import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/schermate/admin.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['it', 'fr']) {
    testWidgets('admin_interruttori offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataAdmin(gioco: g, schedaIniziale: 18,
          dettaglio: true, interruttoriProva: lingua == 'it' ? const {} : null),
          (req) async => http.Response('{}', 503));
      await t.pumpAndSettle();
      if (lingua == 'it') {
        final vuoto = find.text('Nessuna funzione disponibile.');
        await t.scrollUntilVisible(vuoto, 100, scrollable: find.byType(Scrollable).first);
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
