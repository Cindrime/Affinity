import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Il codice mostra quante cifre sono state inserite', (t) async {
    await apriVista(t, 'fr', (g) => SchermataStanze(gioco: g),
        (_) async => http.Response('{}', 503), registrato: true);
    await t.tap(find.text(tr('Entra con codice')));
    await t.pumpAndSettle();
    expect(find.text('0/5'), findsOneWidget);
    await t.enterText(find.byType(EditableText), '1a2');
    await t.pumpAndSettle();
    expect(find.text('2/5'), findsOneWidget);
    await t.enterText(find.byType(EditableText), '123456');
    await t.pumpAndSettle();
    expect(find.text('5/5'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
