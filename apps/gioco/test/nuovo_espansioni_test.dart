import 'dart:ui' show SemanticsAction;
import 'package:affinity/schermate/espansioni.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final disponibile in [true, false]) {
    testWidgets('Espansione, prezzo disponibile $disponibile', (t) async {
      await apriVista(t, disponibile ? 'fr' : 'de', (g) => ListView(children: [
        EspansioniNegozio(gioco: g, catalogoProva: [
          {'id': 'test', 'titolo': 'Test', 'taglia': 'piccolo', if (disponibile) 'prezzoMonete': 10},
        ]),
      ]), (_) async => http.Response('{}', 200), registrato: true);
      expect(find.text(tr('Prezzo non disponibile')), disponibile ? findsNothing : findsOneWidget);
      expect(t.getSemantics(find.text('Test')).getSemanticsData().hasAction(SemanticsAction.tap), disponibile);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
