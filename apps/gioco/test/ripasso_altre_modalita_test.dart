import 'dart:async';
import 'package:affinity/schermate/altre_modalita.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['iniziale', 'attesa', 'errore']) {
    testWidgets('Altre modalità, Daily $stato', (t) async {
      var n = 0;
      final risposta = Completer<http.Response>();
      final g = await apriVista(t, stato == 'iniziale' ? 'fr' : 'de', (g) {
        if (stato != 'iniziale') unawaited(g.prefs.setInt('affinity-percorso-ospite-solo', g.catalogo.solo.length));
        if (stato == 'errore') {
          g.catalogo.ordineDaily.clear();
          g.catalogo.base.clear();
        }
        return SchermataAltreModalita(gioco: g);
      }, (req) async {
        if (req.url.path != '/api/daily') return http.Response('{}', 503);
        n++;
        return risposta.future;
      });
      if (stato == 'iniziale') {
        expect(find.text(tr('Dopo il Solo')), findsWidgets);
      } else {
        final azione = find.text(tr('Gioca il Daily'));
        await t.scrollUntilVisible(azione, 120);
        await t.pumpAndSettle();
        final prima = n;
        await t.tap(azione);
        await t.tap(azione);
        await t.pump();
        expect(n, prima + 1);
        expect(find.text(tr('Caricamento…')), findsWidgets);
        if (stato == 'attesa') g.progressi.ultimaDaily = Progressi.giorno(g.oggiDaily);
        risposta.complete(http.Response('{}', 503));
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        expect(find.text(tr(stato == 'attesa' ? 'Completata' : 'Gioca il Daily')), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
