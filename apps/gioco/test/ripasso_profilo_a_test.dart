import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final account in [false, true]) {
    testWidgets('Profilo, comando accessibile con account $account', (t) async {
      final g = await apriVista(t, account ? 'fr' : 'de',
          (g) => SchermataProfilo(gioco: g),
          (req) async => http.Response('{}', 200), registrato: account);
      final nome = find.text(account ? '@${g.account.nick}' : tr('Ospite'));
      final comando = find.ancestor(of: nome, matching: find.byType(GestureDetector)).first;
      expect(t.getSize(comando).height, greaterThanOrEqualTo(48));
      expect(t.getSemantics(nome).getSemanticsData().hint,
          tr(account ? 'Modifica' : 'Accedi o crea account'));
      expect(find.text(tr('Scegli uno stato pubblico')), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
