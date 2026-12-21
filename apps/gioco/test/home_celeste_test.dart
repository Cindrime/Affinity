import 'package:affinity/main.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/barra_grafica.dart';
import 'package:affinity/widget/home/sala_celeste.dart';
import 'package:affinity/widget/orbi.dart';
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

  testWidgets('Con il telefono girato resta la Home con l’orbe', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 503)));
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
    expect(find.byType(FondaleSalaCeleste), findsNothing);
    expect(find.byType(OrbGioca), findsWidgets);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
