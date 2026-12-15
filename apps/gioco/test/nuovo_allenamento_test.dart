import 'package:affinity/schermate/allenamento.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Salta indica quale attività si lascia', (t) async {
    var uscite = 0;
    await apriVista(t, 'fr', (g) => Allenamento(
      gioco: g, titolo: tr('Allenamento'), enigma: g.catalogo.liberi.first,
      guidata: true, esci: () => uscite++, azioni: (_) => const SizedBox(),
    ), (_) async => http.Response('{}', 503));
    await t.tap(find.byTooltip("${tr('Salta')} · ${tr('Allenamento')}"));
    await t.pump();
    expect(uscite, 1);
    await t.pumpWidget(const SizedBox());
  });
}
