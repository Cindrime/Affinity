import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Bacheca, il conteggio identifica i premi in $lingua', (t) async {
      final g = await apriVista(t, lingua, (g) => SchermataBacheca(gioco: g),
          (_) async => http.Response('{}', 200));
      final nome = find.text(tr('Premi'));
      final totale = find.text(rapportoBacheca(g.progressi, trofeiBacheca()));
      expect(t.getRect(nome).bottom, lessThanOrEqualTo(t.getRect(totale).top + .1));
      expect(t.getCenter(nome).dx, closeTo(t.getCenter(totale).dx, .1));
      await t.tap(find.text(tr('Trofei')));
      await t.pumpAndSettle();
      expect(totale, findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
