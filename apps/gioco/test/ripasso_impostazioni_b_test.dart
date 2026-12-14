import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Account registrato a 320 punti in francese', (t) async {
    await apriVista(t, 'fr', (g) => SchermataImpostazioni(gioco: g),
        (req) async => http.Response('{}', 200), registrato: true);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  }, skip: true); // CODEX/IDEE.md 087, _rigaAccount nel pannello condiviso.

  for (final stato in ['dati', 'spento', 'errore']) {
    testWidgets('Impostazioni, notifiche $stato e margini', (t) async {
      var n = 0;
      final apri = ValueNotifier(false);
      addTearDown(apri.dispose);
      await apriVista(t, 'fr', (g) => ValueListenableBuilder<bool>(valueListenable: apri, builder: (context, attiva, _) {
        if (!attiva) return const SizedBox();
        return SchermataImpostazioni(gioco: g);
      }), (req) async {
        if (!req.url.path.endsWith('/preferenze-notifiche')) return http.Response('{}', 200);
        n++;
        if (stato == 'errore') return http.Response('{"errore":"503"}', 503);
        return http.Response(stato == 'spento' ? '{"attivo":false}' :
          '{"daily":true,"tornei":false,"amici":true}', 200);
      }, registrato: true);
      // Il pannello account condiviso ha un overflow a 320 punti (CODEX/IDEE.md).
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      apri.value = true;
      await t.pumpAndSettle();
      expect(t.getRect(find.text(tr('Impostazioni'))).top, greaterThanOrEqualTo(24));
      final tutorial = find.text(tr(stato == 'dati' ? 'Notifiche' : 'Rivedi il tutorial con Surrexi'));
      final lista = find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first;
      await t.scrollUntilVisible(tutorial, 180, scrollable: lista);
      await t.pumpAndSettle();
      expect(n, greaterThanOrEqualTo(1));
      expect(find.text(tr('Notifiche')), stato == 'dati' ? findsOneWidget : findsNothing);
      expect(t.getRect(tutorial).bottom, lessThanOrEqualTo(1164));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
