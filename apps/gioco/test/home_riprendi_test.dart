import 'package:affinity/main.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/frase_giorno.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final sospesa in [false, true]) {
    testWidgets('Home e ordine dei suggerimenti, partita sospesa $sospesa', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 503)));
      await t.runAsync(() => Lingua.scegli(sospesa ? 'fr' : 'de'));
      await g.prefs.setBool('affinity-intro', true);
      g.account.token = 'test';
      g.progressi.accessoUltimo = Progressi.giorno(DateTime.now());
      if (sospesa) {
        await g.prefs.setStringList(g.chiaveRivincitaSolo, [
          g.catalogo.base.first.id, 'test', '25', '2020-01-01',
        ]);
      }
      // Simula il motore già disponibile sul telefono. Isoliamo la Home dal download iniziale.
      final stato = Gioco.statoMotore.value;
      addTearDown(() => Gioco.statoMotore.value = stato);
      Gioco.statoMotore.value = null;
      await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      await t.tap(find.byKey(const ValueKey('home-oggi')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      final carta = find.text(tr('Riprendi il tuo enigma'));
      final frase = find.byType(FraseInHome, skipOffstage: false);
      expect(frase, findsOneWidget);
      expect(carta, sospesa ? findsOneWidget : findsNothing);
      if (sospesa) {
        expect(t.getBottomLeft(carta).dy, lessThan(t.getTopLeft(frase).dy));
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
