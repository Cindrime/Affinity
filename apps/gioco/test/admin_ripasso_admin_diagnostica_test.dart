import 'package:affinity/schermate/admin_diagnostica.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['it', 'fr']) {
    testWidgets('admin_diagnostica offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SafeArea(child: ListView(children: [
        ColpoDOcchio(errori: lingua == 'it' ? 0 : null),
      ])),
          (req) async => http.Response('{}', 503));
      expect(find.text('A colpo d’occhio'), findsOneWidget);
      expect(find.textContaining(lingua == 'it' ? 'Nessun errore' : 'Dati non disponibili'), findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
