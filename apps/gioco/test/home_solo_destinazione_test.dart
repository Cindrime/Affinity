import 'package:affinity/main.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart' show ParoleIntere;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final completo in [false, true]) {
    testWidgets('Destinazione Solo Mode, percorso completo $completo', (t) async {
      t.view.physicalSize = const Size(390, 1600);
      t.view.devicePixelRatio = 1;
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
      // Simula il motore già disponibile sul telefono. Isoliamo la Home dal download iniziale.
      final stato = Gioco.statoMotore.value;
      addTearDown(() => Gioco.statoMotore.value = stato);
      Gioco.statoMotore.value = null;
      await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      final etichette = t.widgetList<ParoleIntere>(find.byType(ParoleIntere, skipOffstage: false)).map((e) => e.testo);
      expect(etichette, contains(tr(completo ? 'Catalogo' : 'Percorso iniziale')));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
