import 'dart:async';
import 'package:affinity/schermate/posta.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/posta.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['dati', 'vuoto', 'corrotto']) {
    testWidgets('Posta locale $stato con premio disponibile', (t) async {
      var inizializzata = false;
      final g = await apriVista(t, stato == 'vuoto' ? 'de' : 'fr', (g) {
        if (!inizializzata) {
          inizializzata = true;
          unawaited(g.prefs.setString('affinity-posta', switch (stato) {
            'dati' => '[{"id":"test","titolo":"Test","testo":"Test 123","tipo":"avviso"}]',
            'vuoto' => '[]',
            _ => '{',
          }));
        }
        return SchermataPosta(gioco: g);
      }, (req) async => http.Response('{}', 503));
      expect(find.text(tr('Ritira')), findsOneWidget);
      if (stato == 'dati') {
        final elimina = find.byTooltip(tr('Elimina messaggio'));
        await t.scrollUntilVisible(elimina, 120);
        await t.pump();
        expect(t.getSize(elimina).height, greaterThanOrEqualTo(44));
        await t.tap(elimina);
        await t.pumpAndSettle();
        expect(Posta.tutte(g.prefs), hasLength(1));
        await t.tap(find.text(tr('Annulla')));
        await t.pumpAndSettle();
        expect(Posta.tutte(g.prefs), hasLength(1));
        await t.tap(elimina);
        await t.pumpAndSettle();
        await t.tap(find.text(tr('Elimina per sempre')));
        await t.pumpAndSettle();
        expect(Posta.tutte(g.prefs), isEmpty);
      }
      await t.scrollUntilVisible(find.text(tr('Nessun messaggio per ora.')), 120);
      expect(find.text(tr('Nessun messaggio per ora.')), findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
