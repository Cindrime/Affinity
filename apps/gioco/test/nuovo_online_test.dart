import 'package:affinity/schermate/online.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Nel torneo si distingue la partita già giocata', (t) async {
    await apriVista(t, 'fr', (g) => SchermataTorneo(gioco: g, prova: {
      'attivo': true, 'premi': [3, 2, 1],
      'enigmi': g.catalogo.liberi.take(2).map((e) => e.id).toList(),
      'mio': {'fatti': [0]},
    }), (_) async => http.Response('{}', 503));
    await t.scrollUntilVisible(find.text('Déjà joué'), 120);
    await t.pumpAndSettle();
    expect(find.text('Déjà joué'), findsOneWidget);
    expect(find.text(tr('tocca per giocare')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
