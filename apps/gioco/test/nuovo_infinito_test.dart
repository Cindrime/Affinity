import 'package:affinity/schermate/infinito.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Il minimo è visibile prima di inviare il tema', (t) async {
    await apriVista(t, 'de', (g) => SchermataInfinito(gioco: g),
        (_) async => http.Response('{}', 503));
    final minimo = find.text('Thema (mindestens 3 Buchstaben)');
    expect(minimo, findsOneWidget);
    await t.enterText(find.byType(EditableText), 'ab');
    await t.pumpAndSettle();
    expect(minimo, findsOneWidget);
    expect(find.text(tr('Scrivi un tema (almeno 3 lettere).')), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
