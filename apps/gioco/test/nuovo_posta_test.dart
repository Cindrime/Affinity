import 'package:affinity/schermate/posta.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/missioni.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['fr', 'de']) {
    testWidgets('Importo prima del ritiro in $lingua', (t) async {
      final g = await apriVista(t, lingua, (g) => SchermataPosta(gioco: g),
          (_) async => http.Response('{}', 200));
      final giorno = Obiettivi.accessoDiOggi(g.progressi)!;
      final monete = Obiettivi.premiAccesso[giorno - 1];
      final importo = find.text(trN(monete, '{n} moneta', '{n} monete'));
      final ritira = find.text(tr('Ritira'));
      await t.ensureVisible(ritira);
      await t.pump();
      expect(t.getRect(importo).bottom, lessThan(t.getRect(ritira).top));
      await t.tap(ritira);
      await t.pumpAndSettle();
      expect(importo, findsNothing);
      expect(ritira, findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
