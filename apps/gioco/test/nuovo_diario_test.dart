import 'package:affinity/schermate/diario.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final vuoto in [true, false]) {
    testWidgets('Diario senza pagine $vuoto', (t) async {
      await apriVista(t, vuoto ? 'de' : 'fr', (g) => SchermataDiario(gioco: g),
          (_) async => http.Response(vuoto ? '{"pagine":[]}' : '{}', vuoto ? 200 : 503));
      expect(find.text(tr('Nessuna pagina per ora.')), vuoto ? findsOneWidget : findsNothing);
      expect(find.text(tr('Riprova')), vuoto ? findsNothing : findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
