import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('minigiochi offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataMinigiochi(gioco: g),
          (req) async => http.Response('{}', 503));
      for (final titolo in ['Filo', 'Catena', 'Intruso', 'Ponte', 'Ordina', 'Svela']) {
        final voce = find.text(tr(titolo));
        // il minigioco del giorno sta in cima: si riparte sempre da lì
        await t.drag(find.byType(ListView).first, const Offset(0, 2000));
        await t.pumpAndSettle();
        await t.scrollUntilVisible(voce, 110);
        await t.pumpAndSettle();
        expect(voce.hitTestable(), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
