import 'dart:async';
import 'package:affinity/main.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final (lingua, totale) in [('de', 2), ('fr', 0), ('it', 1), ('pt', 1), ('es', 1), ('en', 1)]) {
    testWidgets('Fine Daily $lingua, attesa, errore e riprova esplicita', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      t.view.padding = const FakeViewPadding(top: 24, bottom: 16);
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final risposta = Completer<http.Response>();
      var invii = 0;
      final g = await preparaGioco(t, server: MockClient((req) async {
        if (req.url.path != '/api/daily/esito') return http.Response('{}', 503);
        if (++invii == 1) return risposta.future;
        return http.Response('{"su":$totale,"primi":[]}', 200);
      }));
      await t.runAsync(() => Lingua.scegli(lingua));
      final stato = Gioco.statoMotore.value;
      addTearDown(() => Gioco.statoMotore.value = stato);
      Gioco.statoMotore.value = null;
      await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
      await t.pump();
      final p = Partita(g.catalogo.base.first, g.sasd, modo: Modo.daily)..arrenditi();
      unawaited(mostraFineGioco(t.element(find.byType(SchermataBenvenuto)), p, g, const Ricompensa()));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text(tr('Caricamento…')), findsWidgets);
      risposta.complete(http.Response('', 503));
      await t.pump();
      await t.pump();
      final azione = find.text(tr('Riprova'));
      await t.ensureVisible(azione);
      await t.pump();
      expect(invii, 1);
      expect(t.getSemantics(azione).label, contains(tr("Riprova")));
      await t.tap(azione);
      await t.pump(const Duration(milliseconds: 300));
      expect(invii, 2);
      await t.pump();
      await t.pump();
      expect(find.text(tr(totale == 2 ? 'Classifica del Daily: {su} giocatori oggi' : 'Classifica del Daily: {su} giocatore oggi', {'su': totale})), findsOneWidget);
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      expect(find.text(tr('Ti è piaciuto questo enigma?')), findsNothing);
      for (final label in [tr('Mi piace'), tr('Non mi piace')]) {
        final voto = find.bySemanticsLabel(label);
        expect(voto, findsOneWidget);
        expect(t.getSize(voto).height, greaterThanOrEqualTo(48));
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      expect(invii, 2);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
