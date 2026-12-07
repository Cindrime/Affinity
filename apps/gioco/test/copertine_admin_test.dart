// Pannello admin «Copertine dei casi» (7/12/2026). Foto: FOTO=1 flutter test --update-goldens test/copertine_admin_test.dart
import 'dart:io';
import 'dart:typed_data';
import 'package:affinity/schermate/admin_copertine.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Percorsi extends Fake with MockPlatformInterfaceMixin implements PathProviderPlatform {
  final String d;
  _Percorsi(this.d);
  @override
  Future<String?> getApplicationSupportPath() async => d;
  @override
  Future<String?> getApplicationDocumentsPath() async => d;
  @override
  Future<String?> getTemporaryPath() async => d;
}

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
  setUpAll(() async {
    if (!fare) return;
    final d = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await _font('AffinitySans', ['assets/caratteri/DMSans.ttf']);
    await _font('AffinitySerif', ['assets/caratteri/CormorantGaramond.ttf']);
    await _font('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'].map((f) => '$d/$f').toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
  });

  testWidgets('copertine dei casi: attuale, proposte, rifai', (tester) async {
    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    PathProviderPlatform.instance = _Percorsi(Directory.systemTemp.createTempSync('copertine').path);
    SharedPreferences.setMockInitialValues({});
    late Gioco g;
    await tester.runAsync(() async => g = await Gioco.carica());
    final f = File('/mnt/project-files/allusive-detective/prova-copertina.jpg');
    final s = File('/mnt/project-files/allusive-detective/prova-sfondo.jpg');
    final cop = f.existsSync() ? f.readAsBytesSync() : Uint8List(0), sf = s.existsSync() ? s.readAsBytesSync() : Uint8List(0);
    final prova = {
      'casi': [
        {
          'id': 'caso-12', 'titolo': 'Il codice sparito nel temporale', 'stato': 'ok',
          'immagini': {
            'copertina': {'fatta': 0, 'inCoda': false, 'prima': false, 'proposte': {'nota': 'un faro sotto la pioggia', 'quando': 1, 'voci': [
              {'n': 'p1', 'pronta': true, 'errore': ''}, {'n': 'p2', 'pronta': true, 'errore': ''}, {'n': 'p3', 'pronta': false, 'errore': ''}]}},
            'sfondo': {'fatta': 0, 'inCoda': true, 'prima': false, 'proposte': null},
          },
        },
        {
          'id': 'caso-11', 'titolo': "L'ultima asta dell'alba", 'stato': 'ok',
          'immagini': {
            'copertina': {'fatta': 5, 'inCoda': false, 'prima': true, 'proposte': null},
            'sfondo': {'fatta': 5, 'inCoda': false, 'prima': false, 'proposte': null},
          },
        },
      ],
    };
    // senza le foto di prova (fuori dal progetto) le immagini restano vuote: si prova solo la pagina
    final immagini = cop.isEmpty || sf.isEmpty
        ? <String, Uint8List>{}
        : {'caso-12:copertina:p1': cop, 'caso-12:copertina:p2': sf, 'caso-11:copertina': cop, 'caso-11:sfondo': sf};
    await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: temaAffinity,
        home: SchermataCopertineCasi(gioco: g, prova: prova, immaginiProva: immagini)));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(milliseconds: 300));
    }
    if (fare) {
      for (final e in find.byType(Image).evaluate()) {
        await tester.runAsync(() => precacheImage((e.widget as Image).image, e));
      }
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Il codice sparito nel temporale'), findsOneWidget);
    expect(find.textContaining('un faro sotto la pioggia'), findsOneWidget);
    expect(find.text('Rifai con Mira'), findsWidgets);
    expect(find.text('Torna a quella di prima'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_copertine/1_copertine.png'));
    await tester.tap(find.text('Rifai con Mira').first);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Disegna'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_copertine/2_rifai.png'));
  });
}
