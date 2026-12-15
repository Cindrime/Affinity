import 'package:affinity/schermate/raccolta.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('La scheda per tema anticipa la vista Costellazioni', (t) async {
    await apriVista(t, 'fr', (g) => SchermataRaccolta(gioco: g),
        (_) async => http.Response('{}', 503));
    expect(find.text(tr('Costellazioni')), findsNothing);
    await t.tap(find.byTooltip(tr('Costellazioni')));
    await t.pumpAndSettle();
    expect(find.text(tr('Costellazioni')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
