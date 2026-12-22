import 'package:affinity/schermate/categorie.dart';
import 'package:affinity/servizi/categorie_nomi.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Nella categoria si distinguono totale e restanti', (t) async {
    final g = await apriVista(t, 'de', (g) => SchermataCategorie(gioco: g),
        (_) async => http.Response('{}', 503));
    final c = g.categorie.tassonomia.keys.firstWhere((c) => g.quantiIn(c).$2 > 0);
    final titolo = find.text(nomeCategoria(c)); // nasce solo quando si scorre fin lì
    await t.scrollUntilVisible(titolo, 120);
    await t.pumpAndSettle();
    await t.tap(titolo.first);
    await t.pumpAndSettle();
    final (tot, liberi) = g.quantiIn(c);
    expect(find.text(trN(tot, '{n} enigma · {liberi} da risolvere',
        '{n} enigmi · {liberi} da risolvere', {'liberi': liberi})),
        findsAtLeastNWidgets(2));
    expect(find.text('$liberi / $tot'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
