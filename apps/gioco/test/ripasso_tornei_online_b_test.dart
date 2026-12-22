import 'package:affinity/schermate/online.dart' show SchermataTorneo;
import 'package:affinity/schermate/tornei_online.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'ripasso_tornei_online_a_test.dart' show torneoDiProva;

void main() {
  testWidgets('Arena a 320 punti con titolo del circuito in tedesco', (t) async {
    await apriVista(t, 'de', (g) => SchermataTorneo(
      gioco: g, prova: const {'premi': [], 'mio': {}},
    ), (req) async => http.Response('{}', 200), registrato: true);
    await t.pump();
    final titolo = find.text(tr('Circuito annuale').toUpperCase());
    expect(t.getRect(titolo).right, lessThanOrEqualTo(320));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });


  for (final stato in ['dati', 'vuoto', 'errore']) {
    testWidgets('Torneo $stato, margini e aggiornamenti solo in primo piano', (t) async {
      var letture = 0;
      await apriVista(t, 'fr', (g) => SchermataTorneoOnline(gioco: g, id: 'test'), (req) async {
        if (!req.url.path.endsWith('/torneo-stato')) return http.Response('{}', 200);
        letture++;
        if (stato == 'errore') return http.Response('{"errore":"503"}', 503);
        if (stato == 'vuoto') return http.Response('{}', 200);
        return torneoDiProva();
      }, registrato: true);
      final vista = find.byType(SchermataTorneoOnline);
      final azione = stato == 'dati' ? find.text(tr('Regole')) : find.text(tr('Riprova'));
      await t.ensureVisible(azione);
      await t.pump();
      expect(t.getRect(azione).bottom, lessThanOrEqualTo(552));
      if (stato == 'dati') {
        await t.tap(azione);
        await t.pump();
        final schede = find.ancestor(of: azione, matching: find.byType(AnimatedContainer));
        expect(t.widget<AnimatedContainer>(schede.first).duration, Duration.zero);
      }
      final nav = Navigator.of(t.element(vista));
      nav.push(PageRouteBuilder<void>(pageBuilder: (c, a, b) => const SizedBox.expand()));
      await t.pump();
      await t.pump(const Duration(seconds: 5));
      expect(letture, 1);
      nav.pop();
      await t.pump();
      t.view.physicalSize = const Size(820, 1180);
      await t.pump(const Duration(seconds: 4));
      await t.pump();
      expect(letture, 2);
      expect(t.getRect(vista).center.dx, closeTo(410, .5));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
      expect(letture, 2);
    });
  }
}
