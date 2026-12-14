import 'package:affinity/main.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final stato in ['dati', 'vuoto', 'errore']) {
    testWidgets('Home con $stato, area sicura e movimento ridotto', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      t.view.padding = const FakeViewPadding(top: 24, bottom: 16);
      addTearDown(t.view.reset);
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final g = await preparaGioco(t, server: MockClient((_) async =>
          http.Response('{}', stato == 'errore' ? 503 : 200)));
      await g.prefs.setBool('affinity-intro', true);
      g.account.token = 'test';
      if (stato != 'vuoto') {
        await g.prefs.setInt('affinity-percorso-${g.account.codice}-solo', g.catalogo.solo.length);
      }
      await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final menu = find.byKey(const ValueKey('menu-home'));
      expect(t.getRect(menu).top, greaterThanOrEqualTo(24));
      final ruota = find.bySemanticsLabel(tr('Ruota delle stelle: giro gratis pronto'));
      if (stato == 'vuoto') {
        expect(ruota, findsNothing);
      } else {
        expect(ruota, findsOneWidget);
        final prima = t.getRect(ruota);
        expect(prima.right, lessThanOrEqualTo(320));
        expect(prima.shortestSide, greaterThanOrEqualTo(44));
        expect(find.descendant(of: ruota, matching: find.byType(TweenAnimationBuilder<double>)), findsNothing);
        await t.pump(const Duration(seconds: 3));
        expect(t.getRect(ruota), prima);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      expect(t.getRect(menu).right, lessThanOrEqualTo(730));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
