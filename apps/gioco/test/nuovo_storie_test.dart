import 'package:affinity/schermate/espansioni.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final biblioteca in [false, true]) {
    testWidgets('Percorso iniziale, solo biblioteca $biblioteca', (t) async {
      final g = await apriVista(t, biblioteca ? 'fr' : 'de',
          (g) => EspansioniNegozio(gioco: g, storie: true, soloBiblioteca: biblioteca),
          (_) async => http.Response('{}', 503));
      expect(g.prossimoSolo, isNotNull);
      expect(find.text(Gioco.avvisoPercorsoSolo), biblioteca ? findsNothing : findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
