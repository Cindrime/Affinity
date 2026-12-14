import 'package:affinity/schermate/allenamento.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['guidato', 'normale', 'senza indizi']) {
    testWidgets('Allenamento offline $stato', (t) async {
      var uscite = 0;
      await apriVista(t, stato == 'normale' ? 'fr' : 'de', (g) {
        final e = g.catalogo.liberi.first;
        return Allenamento(gioco: g, titolo: tr('Allenamento'),
          enigma: stato == 'senza indizi' ? e.copia(indizi: []) : e,
          guidata: stato != 'normale', esci: () => uscite++,
          azioni: (_) => const SizedBox());
      }, (req) async => http.Response('{}', 503));
      if (stato == 'senza indizi') {
        expect(find.text(tr("Enigma non disponibile su questo telefono: aggiorna l'app.")), findsOneWidget);
      } else {
        final aiuto = find.text(tr('Altro indizio'));
        await t.scrollUntilVisible(aiuto, 98);
        await t.pump();
        await t.tap(aiuto);
        await t.pump();
        expect(t.takeException(), isNull);
      }
      final salta = find.text(tr('Salta'));
      await t.scrollUntilVisible(salta, -120);
      await t.pump();
      await t.ensureVisible(salta);
      await t.pump();
      expect(t.getRect(salta).top, greaterThanOrEqualTo(24));
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.tap(salta);
      await t.pump();
      expect(uscite, 1);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
