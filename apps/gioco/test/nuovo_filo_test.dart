import 'package:affinity/schermate/filo.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Annullare mantiene disponibile la sola ipotesi', (t) async {
    Filo? filo;
    await apriVista(t, 'fr', (g) {
      filo ??= Filo.crea(g.catalogo.liberi, (e) => g.temi[e.parolaItaliana],
          g.progressi.risolti)!..registra(true)..registra(false);
      return SchermataFilo(gioco: g, filo: filo);
    }, (_) async => http.Response('{}', 503));
    final azione = find.text(tr('Indovina il filo'));
    await t.scrollUntilVisible(azione, 140);
    await t.pumpAndSettle();
    await t.tap(azione);
    await t.pumpAndSettle();
    await t.tap(find.text(tr('Annulla')));
    await t.pumpAndSettle();
    expect(filo!.ipotesi, isNull);
    expect(filo!.puoIndovinare, isTrue);
    expect(find.text(tr('Qual è il filo?')), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
