// Diagnostica admin leggibile (13/12/2026, «Non si capisce molto»): colpo d'occhio, «x su y», tabella con intestazioni.
// Foto (facoltative): FOTO=1 flutter test --update-goldens test/admin_diagnostica_test.dart
import 'dart:convert';
import 'dart:io';
import 'package:affinity/schermate/admin_diagnostica.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _font(String famiglia, List<String> file) async {
  final l = FontLoader(famiglia);
  var n = 0;
  for (final f in file) {
    final x = File(f);
    if (x.existsSync()) {
      l.addFont(Future.value(ByteData.view(x.readAsBytesSync().buffer)));
      n++;
    }
  }
  if (n > 0) await l.load();
}

void main() {
  final fare = Platform.environment['FOTO'] == '1';
  // stessa forma della risposta di /api/gestione/imbuto (eco/imbuto.js), con i numeri della foto di Andrei del 13/12
  final dati = jsonDecode(File('test/dati/imbuto_prova.json').readAsStringSync()) as Map<String, dynamic>;

  setUpAll(() async {
    if (!fare) return;
    final d = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await _font('AffinitySans', ['assets/caratteri/DMSans.ttf']);
    await _font('AffinitySerif', ['assets/caratteri/CormorantGaramond.ttf']);
    await _font('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'].map((f) => '$d/$f').toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
  });

  test('numeri: «x su y» uguali alle percentuali del server, giorni non finiti esclusi', () {
    final i = NumeriImbuto.da(dati);
    expect(i.installazioni, 11);
    expect(i.dalBrowser, 1);
    expect((i.partita.n, i.partita.su, i.partita.percento), (6, 11, 55));
    expect((i.parola.n, i.parola.su, i.parola.percento), (5, 11, 45));
    expect((i.giornoDopo.n, i.giornoDopo.su, i.giornoDopo.percento), (6, 10, 60));
    expect((i.setteGiorni.n, i.setteGiorni.su, i.setteGiorni.percento), (2, 6, 33));
    // sotto i 10 telefoni niente verde/rosso
    expect(i.setteGiorni.esito(15, 8), Esito.pochiDati);
    expect(const Misura(null, null).testoPercento, '—');
    expect(giornoBreve('2026-12-13'), 'dom 13 dic');
  });

  testWidgets('schermata: colpo d\'occhio, caselle, tabella con intestazioni e «—»', (tester) async {
    tester.view.physicalSize = const Size(1290, 2796 * 2.3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final appStore = TextEditingController(text: '${dati['appStore']}');
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: temaAffinity,
      home: Scaffold(
        backgroundColor: kInchiostro,
        // tutto costruito subito (una ListView costruisce solo ciò che entra nello schermo)
        body: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(12, 50, 12, 28), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColpoDOcchio(segnalazioniDaGuardare: 0, errori: 0, erroriVolte: 0, imbuto: NumeriImbuto.da(dati)),
            PannelloNuoviGiocatori(dati: dati),
            PannelloLinkSfida(dati: dati, appStore: appStore, onSalva: () {}),
          ],
        )),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('A colpo d’occhio'), findsOneWidget);
    expect(find.text('6 su 11'), findsOneWidget);
    expect(find.text('6 su 10'), findsOneWidget);
    expect(find.text('Instal-\nlazioni'), findsOneWidget);
    expect(find.text('Giorno\ndopo'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(5)); // 13/12 senza giorno dopo né 7 giorni, 11/12-06/12 senza 7 giorni
    expect(find.text('Anteprime social', skipOffstage: false), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_diagnostica/diagnostica.png'));
  });
}
