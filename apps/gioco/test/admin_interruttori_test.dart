// Interruttori del pannello admin (13/12/2026): tutte le funzioni accendibili in un posto solo, home in sezioni.
// Foto (facoltative): FOTO=1 flutter test --update-goldens test/admin_interruttori_test.dart
import 'dart:convert';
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
    await _font('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'].map((f) => '$d/$f').toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
  });

  testWidgets('home in sezioni con Interruttori in cima, ricerca, scheda Interruttori', (tester) async {
    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    PathProviderPlatform.instance = _Percorsi(Directory.systemTemp.createTempSync('admin').path);
    SharedPreferences.setMockInitialValues({});
    late Gioco g;
    await tester.runAsync(() async => g = await Gioco.carica());
    // stessa forma della risposta di /api/gestione/interruttori (generata da eco/interruttori.js)
    final prova = jsonDecode(File('test/dati/interruttori_prova.json').readAsStringSync()) as Map<String, dynamic>;
    Widget pannello(int scheda, bool dettaglio) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: temaAffinity,
          home: SchermataAdmin(gioco: g, numeriniProva: const {'enigmi': 3}, interruttoriProva: prova, schedaIniziale: scheda, dettaglio: dettaglio),
        );
    Future<void> aspetta() async {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 900));
    }

    // home: prima le Impostazioni con gli Interruttori, poi le sezioni
    await tester.pumpWidget(pannello(0, false));
    await aspetta();
    expect(find.text('Oggi'), findsOneWidget);
    // le sezioni sono chiuse: si aprono col dito
    await tester.scrollUntilVisible(find.byKey(const ValueKey('sezione-Impostazioni')), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Contenuti'), findsOneWidget);
    expect(find.text('Impostazioni'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sezione-Impostazioni')));
    await aspetta();
    expect(find.text('Interruttori'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_interruttori/1_home.png'));
    // la ricerca della home trova le sezioni anche per descrizione
    await tester.enterText(find.byType(TextField).first, 'backup');
    await aspetta();
    expect(find.text('Backup'), findsOneWidget);
    expect(find.text('Catalogo'), findsNothing);

    // scheda Interruttori
    await tester.pumpWidget(pannello(18, true));
    await aspetta();
    expect(find.text('Tutte le funzioni accendibili'), findsOneWidget);
    expect(find.text('Modalità di gioco'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_interruttori/2_interruttori.png'));
    // filtro «Cambiati»: solo le voci diverse dal predefinito (fasce accese, Lampo spento, monete accese, pubblica da sola spenta)
    await tester.tap(find.text('Cambiati'));
    await aspetta();
    expect(find.text('Lampo'), findsOneWidget);
    expect(find.text('Detective'), findsNothing);
    expect(find.text('Tornei per fuso orario'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_interruttori/3_cambiati.png'));
    await tester.tap(find.text('Tutti'));
    await aspetta();
    // ricerca
    await tester.enterText(find.byType(TextField).first, 'video');
    await aspetta();
    expect(find.text('Video con premio'), findsOneWidget);
    expect(find.text('Lampo'), findsNothing);
    // voce delicata: chiede conferma prima di cambiare
    await tester.enterText(find.byType(TextField).first, 'interruttore generale');
    await aspetta();
    expect(find.text('Guadagni (interruttore generale)'), findsOneWidget);
    await tester.ensureVisible(find.byType(Switch).first);
    await aspetta();
    await tester.tap(find.byType(Switch).first);
    await aspetta();
    expect(find.text('Accendere «Guadagni (interruttore generale)»?'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_interruttori/4_conferma.png'));
    await tester.tap(find.text('Accendi'));
    await aspetta();
    expect(find.text('ACCESO'), findsWidgets);
    // voce in arrivo: lucchetto, niente interruttore
    await tester.enterText(find.byType(TextField).first, 'email');
    await aspetta();
    expect(find.byWidgetPredicate((w) => w is SegnoComando && w.segno == SegnoCeleste.blocco), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(find.textContaining('PR 306'), findsOneWidget);
  });
}
