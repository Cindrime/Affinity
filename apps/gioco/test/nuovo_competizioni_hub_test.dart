import 'package:affinity/schermate/competizioni_hub.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Classifiche spiega il confronto senza gergo', (t) async {
    await apriVista(t, 'fr', (g) => SchermataCompetizioni(gioco: g),
        (_) async => http.Response('{}', 503), registrato: true);
    final voce = find.text('Compare ton score en duel à celui des autres joueurs.');
    final lista = find.descendant(of: find.byType(ListView).first,
        matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(voce, 160, scrollable: lista);
    await t.pumpAndSettle();
    expect(voce, findsOneWidget);
    expect(find.text(tr('Guarda le posizioni')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
