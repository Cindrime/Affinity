import 'dart:async';
import 'dart:convert';
import 'package:affinity/schermate/torneo_serale.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final attivo in [true, false]) {
    testWidgets('Serale con recupero da errore, attivo $attivo', (t) async {
      var n = 0;
      final risposta = Completer<http.Response>();
      await apriVista(t, attivo ? 'de' : 'fr', (g) => SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [TorneoSerale(gioco: g)])),
          (req) async {
        if (!req.url.path.endsWith('/serale')) return http.Response('{}', 200);
        if (++n == 1) return http.Response('{"errore":"503"}', 503);
        return risposta.future;
      }, registrato: true);
      final vista = find.byType(TorneoSerale);
      final riprova = find.descendant(of: vista, matching: find.text(tr('Riprova')));
      await t.ensureVisible(riprova);
      await t.pump();
      await t.tap(riprova);
      await t.tap(riprova);
      await t.pump();
      expect(n, 2);
      expect(find.text(tr('Caricamento…')), findsWidgets);
      risposta.complete(http.Response(jsonEncode({
        'attivo':attivo, 'restano':5, 'enigmi':[if (attivo) 'test-id-assente'],
        'classifica': [if (attivo) {'nick':'test', 'punti':123456, 'fatti':3}],
      }), 200));
      await t.pump();
      await t.pump();
      final testo = attivo ? tr("Enigma non disponibile su questo telefono: aggiorna l'app.") : tr('Apre stasera alle 21:00');
      expect(find.text(testo), findsOneWidget);
      await t.ensureVisible(find.text(testo));
      await t.pump();
      expect(t.getRect(find.text(testo)).bottom, lessThanOrEqualTo(552));
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
