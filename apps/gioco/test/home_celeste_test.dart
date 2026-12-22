import 'package:affinity/main.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/barra_grafica.dart';
import 'package:affinity/widget/home/sala_celeste.dart';
import 'package:affinity/widget/orbi.dart';
import 'package:affinity/widget/pc_largo.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

/// Edizione Celestial: la Home come sala dell'osservatorio.
void main() {
  setUp(() => SchermataHome.salaCeleste = true);
  tearDown(() => SchermataHome.salaCeleste = false);

  for (final (schermo, margini, scala) in const [
    (Size(430, 932), FakeViewPadding(top: 59, bottom: 34), 1.0),
    (Size(390, 844), FakeViewPadding(top: 47, bottom: 34), 1.3),
    (Size(320, 568), FakeViewPadding(top: 20), 1.3),
  ]) {
    for (final lingua in ['it', 'de']) {
      testWidgets('Sala Celestial su $schermo al ${(scala * 100).round()}% in $lingua', (t) async {
        t.view.physicalSize = schermo;
        t.view.devicePixelRatio = 1;
        t.view.padding = margini;
        t.view.viewPadding = margini;
        t.platformDispatcher.textScaleFactorTestValue = scala;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 503)));
        await t.runAsync(() => Lingua.scegli(lingua));
        await g.prefs.setBool('affinity-intro', true);
        g.account.token = 'test';
        g.progressi.accessoUltimo = Progressi.giorno(DateTime.now());
        await g.prefs.setInt('affinity-percorso-${g.account.codice}-solo', g.catalogo.solo.length);
        final stato = Gioco.statoMotore.value;
        addTearDown(() => Gioco.statoMotore.value = stato);
        Gioco.statoMotore.value = null;
        await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
        await t.pump();
        await t.pump(const Duration(milliseconds: 600));

        expect(find.byType(FondaleSalaCeleste), findsOneWidget);
        // con la sala l'orbe disegnato non c'è: la sfera è nel quadro
        expect(find.byType(OrbGioca), findsNothing);
        final gioca = find.byKey(const ValueKey('home-gioca'));
        final oggi = find.byKey(const ValueKey('home-oggi'));
        final barra = find.byType(BarraInferiore);
        expect(find.byType(SceltaCeleste), findsOneWidget);
        for (final controllo in [gioca, oggi]) {
          final r = t.getRect(controllo);
          expect(r.top, greaterThanOrEqualTo(margini.top));
          expect(r.bottom, lessThanOrEqualTo(t.getRect(barra).top), reason: '$controllo sopra la barra');
        }
        // Oggi non copre la scelta Classica/Classificata
        expect(t.getRect(find.byType(SceltaCeleste)).bottom, lessThanOrEqualTo(t.getRect(oggi).top));
        await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 5));
      });
    }
  }

  for (final (nome, schermo, margini, pc) in const [
    ('iPhone girato', Size(844, 390), FakeViewPadding(left: 47, right: 47, bottom: 21), false),
    ('telefono piccolo girato', Size(667, 375), FakeViewPadding(), false),
    ('tablet girato', Size(1024, 768), FakeViewPadding(top: 24, bottom: 20), false),
    ('PC 1366x768', Size(1366, 768), FakeViewPadding(), true),
    ('PC 1920x1080', Size(1920, 1080), FakeViewPadding(), true),
  ]) {
    testWidgets('Sala Celestial in largo: $nome', (t) async {
      t.view.physicalSize = schermo;
      t.view.devicePixelRatio = 1;
      t.view.padding = margini;
      t.view.viewPadding = margini;
      PcLargo.perProva = pc;
      addTearDown(() => PcLargo.perProva = null);
      addTearDown(t.view.reset);
      final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 503)));
      await t.runAsync(() => Lingua.scegli('it'));
      await g.prefs.setBool('affinity-intro', true);
      g.account.token = 'test';
      g.progressi.accessoUltimo = Progressi.giorno(DateTime.now());
      await g.prefs.setInt('affinity-percorso-${g.account.codice}-solo', g.catalogo.solo.length);
      final stato = Gioco.statoMotore.value;
      addTearDown(() => Gioco.statoMotore.value = stato);
      Gioco.statoMotore.value = null;
      await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byType(FondaleSalaLarga), findsOneWidget);
      expect(find.byType(FondaleSalaCeleste), findsNothing);
      expect(find.byType(OrbGioca), findsNothing);
      final gioca = t.getRect(find.byKey(const ValueKey('home-gioca')));
      final scelta = t.getRect(find.byType(SceltaCeleste));
      final oggi = t.getRect(find.byKey(const ValueKey('home-oggi')));
      // la sfera a sinistra, i comandi a destra, in ordine e dentro lo schermo
      expect(gioca.right, lessThanOrEqualTo(scelta.left));
      expect(scelta.bottom, lessThanOrEqualTo(oggi.top));
      expect(oggi.right, lessThanOrEqualTo(schermo.width - margini.right));
      final barra = find.byType(BarraInferiore);
      expect(barra, pc ? findsNothing : findsOneWidget);
      if (!pc) expect(oggi.bottom, lessThanOrEqualTo(t.getRect(barra).top + 1));
      await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await t.tap(find.text('Classica').last);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
