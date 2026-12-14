import 'package:affinity/schermate/prova.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['vuota', 'nuova', 'ripresa', 'fallita', 'superata']) {
    testWidgets('Prova offline $stato', (t) async {
      final g = await apriVista(t, ['fallita', 'nuova'].contains(stato) ? 'fr' : 'de', (g) {
        if (stato == 'vuota') {
          g.catalogo.base.clear();
          g.catalogo.extra.clear();
        }
        return SchermataProva(gioco: g, esitiProva: switch (stato) {
          'ripresa' => [true, null, null],
          'fallita' => [false, null, null],
          'superata' => [true, true, true],
          _ => null,
        });
      }, (req) async => http.Response('{}', 503));
      final testo = switch (stato) {
        'vuota' => tr('Non ci sono abbastanza enigmi nuovi per la prova.'),
        'ripresa' => tr('Enigma {prossimo} di 3', {'prossimo': 2}),
        'fallita' => tr('Prova non superata. Domani puoi riprovare con tre enigmi nuovi.'),
        'superata' => tr('Ora sei {a}!', {'a': g.progressi.prossimoGrado ?? g.progressi.grado}),
        _ => tr('Inizia la prova'),
      };
      await t.scrollUntilVisible(find.text(testo), 140, maxScrolls: 12);
      await t.pumpAndSettle();
      expect(find.text(testo), findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
