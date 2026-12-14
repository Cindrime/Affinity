import 'package:affinity/schermate/ruota.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Il costo del giro è distinto dal premio e dal giro gratuito', (t) async {
    final g = await apriVista(t, 'de', (g) {
      g.progressi.monete = 50;
      g.progressi.ruotaGiorno = null;
      return SchermataRuota(gioco: g);
    }, (_) async => http.Response('{}', 503));
    final costo = find.text('Kosten: 50 Münzen');
    await t.ensureVisible(costo);
    await t.pump();
    expect(costo, findsOneWidget);
    expect(find.text(tr('GIRO GRATUITO')), findsOneWidget);
    expect(g.progressi.monete, 50);
    await t.pumpWidget(const SizedBox());
  });
}
