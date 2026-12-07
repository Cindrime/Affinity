// Admin «Segnalati» (dicembre 2026): un riquadro per enigma con la parola, tutti gli indizi
// (quelli bocciati in rosso), la lingua di chi li ha bocciati, i numeri delle partite e tre tasti.
// Foto (facoltative): FOTO=1 flutter test --update-goldens test/segnalati_test.dart
import 'dart:io';
import 'package:affinity/schermate/admin.dart';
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
    await _font('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Italic.ttf'].map((f) => '$d/$f').toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
  });

  testWidgets('segnalati: parola, tutti gli indizi, lingua, numeri e tre tasti', (tester) async {
    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    PathProviderPlatform.instance = _Percorsi(Directory.systemTemp.createTempSync('segnalati').path);
    SharedPreferences.setMockInitialValues({});
    late Gioco g;
    await tester.runAsync(() async => g = await Gioco.carica());
    final segnalazioni = [
      // vecchie segnalazioni: senza lingua; il numero dell'indizio arriva contato da 1
      {'chiave': 'sg:gen-361ad48ecfbaa420118a:2', 'enigma': 'gen-361ad48ecfbaa420118a', 'indizio': 2, 'testo': 'Si usa nelle registrazioni.', 'n': 3},
      {'chiave': 'sg:aehtra-41:3', 'enigma': 'aehtra-41', 'indizio': 3, 'testo': 'Gira la testa senza mai muoversi.', 'n': 2, 'lingue': {'it': 1, 'en': 1}},
      {'chiave': 'sg:aehtra-41:4', 'enigma': 'aehtra-41', 'indizio': 4, 'testo': 'Segue il sole da mattina a sera.', 'n': 1, 'lingue': {'it': 1}},
      {'chiave': 'sg:advanced-091-osmosi:4', 'enigma': 'advanced-091-osmosi', 'indizio': 4, 'testo': 'Il solvente si sposta secondo differenze di potenziale chimico.', 'n': 1},
    ];
    final enigmi = {
      'gen-361ad48ecfbaa420118a': {
        'voti': {'su': 6, 'giu': 1},
        'partite': {'giocate': 23, 'vinte': 14, 'indizi': 3.4},
      },
      'aehtra-41': {
        'parola': 'girasole', 'origine': 'mira', 'stato': 'ok',
        'indizi': ['Ha un cuore pieno di semi.', 'Nei campi d\'estate forma lunghe file gialle.', 'Gira la testa senza mai muoversi.', 'Segue il sole da mattina a sera.', 'Fiore giallo enorme che si volta verso il sole.'],
        'partite': {'giocate': 9, 'vinte': 8, 'indizi': 2.1},
      },
      'advanced-091-osmosi': {},
    };
    Widget pannello() => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: temaAffinity,
          home: SchermataAdmin(gioco: g, segnalazioniProva: segnalazioni, segnalazioniEnigmiProva: enigmi, schedaIniziale: 2, dettaglio: true),
        );
    await tester.pumpWidget(pannello());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 900));

    // la parola al posto del codice gen-…, con la provenienza leggibile
    expect(find.text('MICROFONO'), findsOneWidget);
    expect(find.textContaining('gen-361'), findsNothing);
    expect(find.text('Catalogo del gioco · normale'), findsOneWidget);
    // tutti e 5 gli indizi; il secondo (quello bocciato) segnato con i suoi voti
    expect(find.text('Può essere dinamico o a condensatore.'), findsOneWidget);
    expect(find.text('Trasduttore che converte il suono in un segnale elettrico.'), findsOneWidget);
    expect(find.text('👎 3'), findsOneWidget);
    expect(find.textContaining('🇮🇹 italiano'), findsWidgets);
    await tester.scrollUntilVisible(find.textContaining('giocato 23 volte · risolto 61%'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Rifai con Mira'), findsWidgets);
    expect(find.text('Va bene così'), findsWidgets);
    expect(find.text('Elimina'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Creato da Mira · n. 41'), 200, scrollable: find.byType(Scrollable).first);
    if (fare) await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pump(const Duration(milliseconds: 300));
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_segnalati/1_elenco.png'));

    await tester.scrollUntilVisible(find.text('OSMOSI'), 300, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_segnalati/2_elenco_sotto.png'));

    // «Rifai con Mira»: si scelgono gli indizi sbagliati (quello bocciato è già segnato) e si rifanno solo quelli
    await tester.tap(find.text('Rifai con Mira').last);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Cosa rifare di «osmosi»?'), findsOneWidget);
    expect(find.text('Rifai solo questo indizio'), findsOneWidget);
    await tester.tap(find.text('Una barriera selettiva è essenziale al mio funzionamento.').last);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Rifai solo questi 2 indizi'), findsOneWidget);
    await tester.tap(find.text('Troppo vago').first);
    await tester.pump(const Duration(milliseconds: 200));
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_segnalati/3_rifai.png'));
    await tester.ensureVisible(find.text('Rifai solo questi 2 indizi'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Rifai solo questi 2 indizi'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Mira rifà solo gli indizi 2, 4'), findsOneWidget);
  });
}
