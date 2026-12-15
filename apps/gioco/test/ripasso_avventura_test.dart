import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['vuoto', 'nuovo', 'ripresa']) {
    testWidgets('Avventura offline, $stato', (t) async {
      await apriVista(t, stato == 'nuovo' ? 'de' : 'fr', (g) {
        if (stato == 'vuoto') {
          g.catalogo.base.clear();
          g.catalogo.extra.clear();
          g.catalogo.aehtra.clear();
        } else if (stato == 'ripresa') {
          g.progressi.avventura[mondiAvventura(g).first.livelli.first.id] = 2;
        }
        return SchermataAvventura(gioco: g);
      }, (req) async => http.Response('{}', 503));
      if (stato == 'vuoto') {
        expect(find.text(tr('Catalogo non disponibile.')), findsOneWidget);
      } else {
        final primo = find.bySemanticsLabel(tr('Livello {liv}', {'liv': 1}));
        expect(t.getSize(primo).height, greaterThanOrEqualTo(44));
        expect(t.getSemantics(primo).getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        t.view.physicalSize = const Size(820, 1180);
        await t.pump();
        final secondo = find.bySemanticsLabel(tr('Livello {liv}', {'liv': 2}));
        expect(t.getSemantics(secondo).getSemanticsData().hasAction(SemanticsAction.tap), stato == 'ripresa');
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
