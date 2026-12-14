import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final (lingua, saldo) in [('fr', 1), ('de', 12345678)]) {
    testWidgets('Saldo del negozio riconoscibile in $lingua', (t) async {
      await apriVista(t, lingua, (g) {
        g.progressi.monete = saldo;
        return SchermataNegozio(gioco: g);
      }, (_) async => http.Response('{}', 200));
      final voce = find.byTooltip(trN(saldo, '{n} moneta', '{n} monete'));
      expect(voce, findsOneWidget);
      expect(t.getRect(voce).right, lessThanOrEqualTo(320));
      expect(t.getRect(voce).left, greaterThanOrEqualTo(t.getRect(find.text(tr('Shop'))).right));
      expect(find.descendant(of: voce, matching: find.text(Lingua.numero(saldo))), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
