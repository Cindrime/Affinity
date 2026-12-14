import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final completato in [false, true]) {
    testWidgets('Prerequisito sul sentiero, primo risolto $completato', (t) async {
      await apriVista(t, completato ? 'fr' : 'de', (g) {
        if (completato) g.progressi.avventura[mondiAvventura(g).first.livelli.first.id] = 1;
        return SchermataAvventura(gioco: g);
      }, (_) async => http.Response('{}', 503));
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      final secondo = find.bySemanticsLabel(tr('Livello {liv}', {'liv': 2}));
      expect(t.getSemantics(secondo).getSemanticsData().hint,
          completato ? tr('Gioca') : tr('Completa prima il livello {liv}.', {'liv': 1}));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
