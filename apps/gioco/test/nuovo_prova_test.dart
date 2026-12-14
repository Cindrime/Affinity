import 'package:affinity/schermate/prova.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Prova senza catalogo non mostra tre enigmi bloccati', (t) async {
    await apriVista(t, 'de', (g) {
      g.catalogo.base.clear();
      g.catalogo.extra.clear();
      return SchermataProva(gioco: g);
    }, (_) async => http.Response('{}', 503));
    final vuota = find.text(tr('Non ci sono abbastanza enigmi nuovi per la prova.'));
    await t.scrollUntilVisible(vuota, 100);
    await t.pumpAndSettle();
    expect(vuota, findsOneWidget);
    for (var i = 1; i <= 3; i++) {
      expect(find.text(tr('Enigma {i}{testo}', {'i': i, 'testo': ''})), findsNothing);
    }
    await t.pumpWidget(const SizedBox());
  });
}
