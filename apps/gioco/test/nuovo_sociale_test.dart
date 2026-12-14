import 'package:affinity/schermate/sociale.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Aggiorna le attività vuote con il gesto indicato', (t) async {
    var richieste = 0;
    await apriVista(t, 'de', (g) => SchermataAttivita(gioco: g), (req) async {
      if (req.url.path.endsWith('/attivita-amici')) richieste++;
      return http.Response('{"ok":true,"attivita":[]}', 200);
    }, registrato: true);
    await t.pumpAndSettle();
    final guida = find.text(tr('Trascina verso il basso per aggiornare.'));
    expect(richieste, 1);
    await t.drag(guida, const Offset(0, 450));
    await t.pumpAndSettle();
    expect(richieste, 2);
    await t.pumpWidget(const SizedBox());
  });
}
