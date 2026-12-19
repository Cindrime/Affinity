import 'package:affinity/schermate/online.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Con rete instabile mantieni solo la classifica del filtro corrente', (t) async {
    var chiamate = 0;
    await apriVista(t, 'it', (g) => SchermataClassifica(gioco: g), (r) async {
      if (!r.url.path.endsWith('/classifica')) return http.Response('{}', 200);
      if (++chiamate != 1) return http.Response('{"errore":"503"}', 503);
      return http.Response(
          '{"classifica":[{"nick":"orione","pos":1,"valore":842}],'
          '"mia":{"pos":7,"valore":600},"totale":20}', 200);
    }, registrato: true);
    await t.pumpAndSettle();
    expect(find.text('Tu: 7° su 20'), findsOneWidget);
    await t.tap(find.text('Classificata 1v1'));
    await t.pumpAndSettle();
    expect(find.text('Riprova'), findsOneWidget);
    expect(find.text('Tu: 7° su 20'), findsOneWidget);
    expect(find.byIcon(Icons.public_rounded), findsOneWidget);
    expect(find.text('Tutti'), findsOneWidget);
    expect(find.byIcon(Icons.people_alt_rounded), findsOneWidget);
    await t.tap(find.text('Amici'));
    await t.pumpAndSettle();
    expect(find.text('Tu: 7° su 20'), findsNothing);
    expect(find.text('Riprova'), findsOneWidget);
    expect(chiamate, 3);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
