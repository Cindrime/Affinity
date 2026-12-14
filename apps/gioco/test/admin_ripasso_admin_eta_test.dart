import 'package:affinity/schermate/admin_eta.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['it', 'fr']) {
    testWidgets('admin_eta offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SafeArea(child: ListView(children: [
        PannelloEtaAdmin(dati: lingua == 'it' ? const {} : const {
          'risposte': 2, 'fasce': [{'nome': '18–24', 'n': 0}, {'nome': '25–34', 'n': 2}],
        }),
      ])),
          (req) async => http.Response('{}', 503));
      if (lingua == 'it') {
        expect(find.textContaining('Ancora nessuna risposta'), findsOneWidget);
      } else {
        expect(find.text('0 · 0%'), findsOneWidget);
        expect(find.text('2 · 100%'), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
