import 'package:affinity/main.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
    testWidgets('La guida della barra appare solo alla prima apertura', (t) async {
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
      // Simula il motore già disponibile sul telefono. Isoliamo la Home dal download iniziale.
      final stato = Gioco.statoMotore.value;
      addTearDown(() => Gioco.statoMotore.value = stato);
      Gioco.statoMotore.value = null;
      await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      const key = ValueKey('guida-barra');
      final guida = find.byKey(key);
      expect(guida, findsOneWidget);
      expect(find.text(tr('Guida alla barra')), findsOneWidget);
      expect(find.textContaining('pour revenir ici'), findsNothing);
      await t.tap(find.byKey(const ValueKey('guida-apri')));
      await t.pump();
      for (final voce in ['Home', 'Modalità', 'Shop', 'Club']) {
        expect(find.descendant(of: guida, matching: find.textContaining(tr(voce))), findsOneWidget);
      }
      expect(find.textContaining('pour revenir ici'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('guida-chiudi')));
      await t.pump();
      expect(guida, findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
      await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const ValueKey('menu-home')), findsOneWidget);
      expect(guida, findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
}
