import 'package:affinity/main.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart' show ParoleIntere;
import 'package:affinity/widget/accessi_modalita.dart';
import 'package:affinity/widget/barra_grafica.dart';
import 'package:affinity/widget/orbi.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final (schermo, margini) in const [
    (Size(430, 932), FakeViewPadding(top: 59, bottom: 34)),
    (Size(320, 568), FakeViewPadding(top: 20)),
    (Size(844, 390), FakeViewPadding(left: 44, right: 44, bottom: 21)),
  ]) {
    for (final completo in [false, true]) {
      testWidgets('Home fissa e destinazione Solo Mode, $schermo, percorso completo $completo', (t) async {
        t.view.physicalSize = schermo;
        t.view.devicePixelRatio = 1;
        t.view.padding = margini;
        t.view.viewPadding = margini;
        t.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 503)));
        await t.runAsync(() => Lingua.scegli(completo ? 'fr' : 'de'));
        await g.prefs.setBool('affinity-intro', true);
        g.account.token = 'test';
        g.progressi.accessoUltimo = Progressi.giorno(DateTime.now());
        await g.prefs.setInt('affinity-percorso-${g.account.codice}-solo', g.catalogo.solo.length - (completo ? 0 : 1));
        expect(g.prossimoSolo == null, completo);
        final stato = Gioco.statoMotore.value;
        addTearDown(() => Gioco.statoMotore.value = stato);
        Gioco.statoMotore.value = null;
        await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
        await t.pump();
        await t.pump(const Duration(milliseconds: 600));

        final menu = find.byKey(const ValueKey('menu-home'));
        final oggi = find.byKey(const ValueKey('home-oggi'));
        final orbe = find.byType(OrbGioca).first;
        final barra = find.byType(BarraInferiore);
        final modalita = find.byTooltip(tr('Modalità'));
        expect(t.getRect(menu).top, greaterThanOrEqualTo(margini.top));
        expect(t.getRect(modalita).bottom, lessThanOrEqualTo(schermo.height - margini.bottom));
        for (final controllo in [oggi, orbe]) {
          final r = t.getRect(controllo);
          expect(r.top, greaterThanOrEqualTo(margini.top));
          expect(r.bottom, lessThanOrEqualTo(t.getRect(barra).top));
          expect(find.ancestor(of: controllo, matching: find.byType(Scrollable)), findsNothing);
        }
        final prima = [for (final f in [menu, orbe, oggi, barra]) t.getRect(f)];
        for (final dy in [-160.0, 160.0]) {
          await t.dragFrom(t.getCenter(orbe), Offset(0, dy));
          await t.pump();
          await t.pump(const Duration(milliseconds: 400));
          expect([for (final f in [menu, orbe, oggi, barra]) t.getRect(f)], prima);
        }
        expect(find.byType(AccessiModalita), findsNothing);
        await t.tap(modalita);
        await t.pump();
        await t.pump(const Duration(milliseconds: 600));
        final accessi = find.byType(AccessiModalita);
        expect(accessi, findsOneWidget);
        for (final voce in ['Competizioni', 'Solo Mode', 'Party Mode']) {
          expect(find.descendant(of: accessi, matching: find.text(tr(voce))), findsOneWidget);
        }
        final etichette = t.widgetList<ParoleIntere>(
          find.descendant(of: accessi, matching: find.byType(ParoleIntere)),
        ).map((e) => e.testo);
        expect(etichette, contains(tr(completo ? 'Catalogo' : 'Percorso iniziale')));
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 5));
      });
    }
  }
}
