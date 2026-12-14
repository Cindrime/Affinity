import 'package:affinity/main.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/modalita_hub.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

Future<Gioco> apriVista(WidgetTester t, String lingua, Widget Function(Gioco) pagina,
    Future<http.Response> Function(http.Request) risposta, {bool registrato = false}) async {
  t.view.physicalSize = const Size(320, 568);
  t.view.devicePixelRatio = 1;
  t.view.padding = const FakeViewPadding(top: 24, bottom: 16);
  t.platformDispatcher.textScaleFactorTestValue = 1.3;
  t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final g = await preparaGioco(t, server: MockClient(risposta));
  await t.runAsync(() => Lingua.scegli(lingua));
  final stato = Gioco.statoMotore.value;
  addTearDown(() => Gioco.statoMotore.value = stato);
  Gioco.statoMotore.value = null;
  await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
  await t.pump();
  if (registrato) g.account.token = 'test';
  Navigator.of(t.element(find.byType(SchermataBenvenuto))).push(PageRouteBuilder<void>(
    pageBuilder: (c, a, b) => pagina(g),
  ));
  await t.pump();
  await t.pump(const Duration(seconds: 1));
  return g;
}

void main() {
  for (final stato in [200, 204, 503]) {
    testWidgets('Modalità con evidenza settimanale $stato', (t) async {
      await apriVista(t, stato == 204 ? 'fr' : 'de', (g) => SchermataModalita(gioco: g),
          (req) async => req.url.path == '/api/modalita-settimana'
              ? http.Response(stato == 200 ? '{"attivo":true,"version":1,"modalita":"daily","testo":"TEST"}' : '', stato)
              : http.Response('{}', 503));
      final archivio = find.text(tr('Archivio Daily · Recupera i giorni saltati per continuare la serie'));
      await t.scrollUntilVisible(archivio, 120, scrollable: find.byType(Scrollable).first);
      expect(archivio, findsOneWidget);
      await t.scrollUntilVisible(find.text('DAILY'), -120, scrollable: find.byType(Scrollable).first);
      expect(find.text('DAILY'), findsOneWidget);
      expect(find.text('TEST'), stato == 200 ? findsOneWidget : findsNothing);
      final indietro = find.byTooltip(tr('Indietro'));
      expect(t.getSize(indietro).shortestSide, greaterThanOrEqualTo(44));
      expect(t.getRect(indietro).top, greaterThanOrEqualTo(24));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      expect(t.getRect(indietro).left, greaterThanOrEqualTo(90));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
