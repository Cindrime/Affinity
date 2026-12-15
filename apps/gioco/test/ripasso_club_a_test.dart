import 'dart:async';
import 'package:affinity/schermate/club.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Club $lingua, ricerca fallita e risposta superata', (t) async {
      var n = 0;
      final prima = Completer<http.Response>();
      await apriVista(t, lingua, (g) => SchermataClub(gioco: g), (req) async {
        if (req.url.path.endsWith('/club')) {
          return http.Response('{"inviti":[{"club":"test","da":"test"}]}', 200);
        }
        if (!req.url.path.endsWith('/club-cerca')) return http.Response('{}', 200);
        if (++n == 1) return prima.future;
        if (n == 2) return http.Response('{"errore":"503"}', 503);
        return http.Response('{"risultati":[]}', 200);
      }, registrato: true);
      expect(find.text(tr('Rifiuta')), findsOneWidget);
      expect(tr('Rifiuta'), isNot('Rifiuta'));
      final filtro = find.text(tr('Aperti'));
      await t.scrollUntilVisible(filtro, 150, scrollable: find.descendant(
        of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
      await t.pumpAndSettle();
      await t.tap(filtro);
      await t.pumpAndSettle();
      expect(find.text(tr('Caricamento…')), findsWidgets);
      final posti = find.text(tr('Con posti liberi'));
      await t.ensureVisible(posti);
      await t.pump();
      await t.tap(posti);
      await t.pumpAndSettle();
      final riprova = find.text(tr('Riprova'));
      await t.ensureVisible(riprova);
      await t.pump();
      await t.tap(riprova);
      await t.pumpAndSettle();
      expect(n, 3);
      prima.complete(http.Response('{"errore":"503"}', 503));
      await t.pumpAndSettle();
      expect(find.text("${tr('Risultati')} (0)"), findsOneWidget);
      expect(riprova, findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
