import 'package:affinity/schermate/party_hub.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  for (final (registrato, ospitiSpenti, serveAccesso) in const [
    (false, false, false),
    (false, true, true),
    (true, false, false),
    (true, true, false),
  ]) {
    testWidgets('Party anticipa accesso alle stanze, registrato $registrato, ospiti spenti $ospitiSpenti', (t) async {
      await apriVista(t, 'fr', (g) {
        g.account.ospitiSpenti = ospitiSpenti;
        return SchermataPartyHub(gioco: g);
      },
          (_) async => http.Response('{}', 503), registrato: registrato);
      expect(find.text(tr('Accedi per creare una stanza o entrare con un codice.')),
          serveAccesso ? findsOneWidget : findsNothing);
      expect(find.text(tr('Crea stanza o entra con codice')),
          serveAccesso ? findsNothing : findsOneWidget);
      expect(find.textContaining(tr('Battaglia')), findsOneWidget);
      expect(find.textContaining(tr('2 contro 2')), findsOneWidget);
      expect(find.text(tr('Scegli giocatori e round')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  }
}
