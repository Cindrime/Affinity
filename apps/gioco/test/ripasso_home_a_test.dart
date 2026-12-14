import 'package:affinity/tema.dart';
import 'package:affinity/main.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/posta.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Home $lingua al 130%, menu e posta senza rete', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 503)));
      await t.runAsync(() => Lingua.scegli(lingua));
      await g.prefs.setBool('affinity-intro', true);
      g.account.token = 'test';
      g.progressi.accessoUltimo = Progressi.giorno(DateTime.now());
      for (var i = 0; i < 12; i++) {
        await Posta.aggiungi(g.prefs, Lettera(id: '$i', tipo: 'avviso', titolo: '$i', testo: '$i'));
      }
      // Simula il motore già disponibile sul telefono. Isoliamo la Home dal download iniziale.
      final stato = Gioco.statoMotore.value;
      addTearDown(() => Gioco.statoMotore.value = stato);
      Gioco.statoMotore.value = null;
      await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      final menu = find.byKey(const ValueKey('menu-home'));
      for (final misura in [const Size(568, 320), const Size(320, 568)]) {
        t.view.physicalSize = misura;
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        expect(menu.hitTestable(), findsOneWidget);
        expect(find.byTooltip(tr("Modalità")).hitTestable(), findsOneWidget);
        expect(find.text("9+"), findsOneWidget);
      }
      expect(t.getSize(menu).shortestSide, greaterThanOrEqualTo(44));
      expect(find.text('9+'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('${tr('Posta')} · 12')), findsWidgets);
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      final modo = Notte.modo.value;
      addTearDown(() => Notte.modo.value = modo);
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      for (final luminosita in Brightness.values) {
        t.platformDispatcher.platformBrightnessTestValue = luminosita;
        for (final notte in ['accesa', 'spenta']) {
          Notte.modo.value = notte;
          await t.pump();
          await t.pump(const Duration(milliseconds: 400));
          expect(MediaQuery.platformBrightnessOf(t.element(menu)), luminosita);
          final filtro = find.ancestor(of: menu, matching: find.byWidgetPredicate(
              (w) => w is ColorFiltered && w.colorFilter == Notte.filtro));
          expect(filtro, notte == 'accesa' ? findsOneWidget : findsNothing);
          expect(menu.hitTestable(), findsOneWidget);
          expect(find.text('9+'), findsOneWidget);
        }
      }
      await t.tap(menu);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text(tr('Posta')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
