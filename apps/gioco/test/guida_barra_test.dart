import 'package:affinity/main.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets('La guida in Oggi si espande e compare solo al primo accesso', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 503)));
    await t.runAsync(() => Lingua.scegli('fr'));
    await g.prefs.setBool('affinity-intro', true);
    g.account.token = 'test';
    g.progressi.accessoUltimo = Progressi.giorno(DateTime.now());
    final stato = Gioco.statoMotore.value;
    addTearDown(() => Gioco.statoMotore.value = stato);
    Gioco.statoMotore.value = null;
    final guida = find.byKey(const ValueKey('guida-barra'));

    Future<void> apriOggi() async {
      await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const ValueKey('menu-home')), findsOneWidget);
      expect(guida, findsNothing);
      await t.tap(find.byKey(const ValueKey('home-oggi')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
    }

    await apriOggi();
    expect(guida, findsOneWidget);
    expect(find.text(tr('Guida alla barra')), findsOneWidget);
    expect(find.textContaining('pour revenir ici'), findsNothing);
    final apri = find.byKey(const ValueKey('guida-apri'));
    await t.ensureVisible(apri);
    await t.pump();
    await t.tap(apri);
    await t.pump();
    for (final voce in ['Home', 'Modalità', 'Shop', 'Club']) {
      expect(find.descendant(of: guida, matching: find.textContaining(tr(voce))), findsOneWidget);
    }
    expect(find.textContaining('pour revenir ici'), findsOneWidget);
    final chiudi = find.byKey(const ValueKey('guida-chiudi'));
    await t.ensureVisible(chiudi);
    await t.pump();
    await t.tap(chiudi);
    await t.pump();
    expect(guida, findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));

    // La guida è assente anche riaprendo Oggi, non solo nella Home.
    await apriOggi();
    expect(guida, findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
