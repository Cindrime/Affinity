import 'package:affinity/schermate/mappa.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Senza parole la mappa non invita a toccare stelle', (t) async {
    await apriVista(t, 'de', (g) {
      g.catalogo.base.clear();
      g.catalogo.extra.clear();
      return SchermataMappa(gioco: g, prova: const {});
    }, (_) async => http.Response('{}', 503));
    await t.pumpAndSettle();
    expect(find.text(tr('Catalogo non disponibile.')), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
