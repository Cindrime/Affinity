import 'package:affinity/schermate/tutorial.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Titolo del tutorial visibile anche durante la prova', (t) async {
    await apriVista(t, 'fr', (g) => SchermataTutorial(gioco: g),
        (_) async => http.Response('{}', 503));
    final titolo = find.text('Comment jouer');
    expect(titolo, findsOneWidget);
    await t.tap(find.text(tr('Proviamo!')));
    await t.pumpAndSettle();
    expect(titolo, findsOneWidget);
    expect(find.text(tr('Salta')).hitTestable(), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
