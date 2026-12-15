import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Il record è personale e appare solo se positivo', (t) async {
    await apriVista(t, 'de', (g) {
      g.progressi.recordMini['catena'] = 42;
      g.progressi.recordMini['intruso'] = 0;
      return SchermataMinigiochi(gioco: g);
    }, (_) async => http.Response('{}', 503));
    await t.scrollUntilVisible(find.text(tr('Catena')), 100);
    await t.pumpAndSettle();
    expect(find.textContaining('Persönlicher Rekord: 42'), findsOneWidget);
    await t.scrollUntilVisible(find.text(tr('Intruso')), 100);
    await t.pumpAndSettle();
    expect(find.textContaining('Persönlicher Rekord: 0'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
