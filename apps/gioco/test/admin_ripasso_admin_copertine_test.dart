import 'package:affinity/schermate/admin_copertine.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'package:affinity/servizi/lingua.dart';
void main() {
  for (final lingua in ['it', 'fr']) {
    testWidgets('admin_copertine offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataCopertineCasi(gioco: g,
          prova: lingua == 'it' ? const {'casi': []} : null),
          (req) async => http.Response('{}', 503));
      await t.pumpAndSettle();
      if (lingua == 'it') {
        expect(find.textContaining('Nessun caso da mostrare'), findsOneWidget);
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
