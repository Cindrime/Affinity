// Avvisi in Home, pagine create dal pannello e ordine di Home/menu/modalità decisi dal server (15/12/2026).
// Foto (facoltative): FOTO=1 flutter test --update-goldens test/contenuti_server_test.dart
import 'dart:io';
import 'package:affinity/schermate/admin_contenuti.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/contenuti_server.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/listino.dart';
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

const _avviso = {
  'titolo': {'it': 'Torneo di Natale', 'en': 'Christmas tournament'},
  'testo': {'it': 'Stasera alle 21 si gioca per la coppa d\'inverno.', 'en': 'Tonight at 9 pm we play for the winter cup.'},
  'apri': 'pagina:natale',
  'tasto': {'it': 'Leggi le regole', 'en': 'Read the rules'},
  'icona': 'torneo',
};
const _pagina = {
  'titolo': {'it': 'Regole del torneo', 'en': 'Tournament rules'},
  'blocchi': [
    {'tipo': 'titolo', 'testo': {'it': 'Come si gioca'}},
    {'tipo': 'testo', 'testo': {'it': '10 enigmi, 2 minuti ciascuno. Vince chi trova più parole.'}},
    {'tipo': 'tasto', 'testo': {'it': 'Vai ai tornei'}, 'apri': 'tornei'},
  ],
};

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
  tearDown(() {
    AspettoRemoto.imposta();
    Lingua.codice.value = 'it';
  });

  test('ordine e voci nascoste decisi dal server', () {
    AspettoRemoto.imposta(regole: {'ordine.menu': ['amici', 'posta'], 'nascosti.menu': ['ruota']});
    expect(AspettoRemoto.ordina<String>('menu', {'posta': 'P', 'ruota': 'R', 'amici': 'A', 'profilo': 'F'}), ['A', 'P', 'F']);
    // senza regole resta l'ordine dell'app
    expect(AspettoRemoto.ordina<String>('altro', {'a': '1', 'b': '2'}), ['1', '2']);
  });

  test('prezzi e premi dal pannello (regola listino)', () {
    expect(Listino.prezzo('aiuto-scudo', 120), 120);
    AspettoRemoto.imposta(regole: {'listino': {'prezzi': {'aiuto-scudo': 90}, 'premi': {'costellazione': 80}}});
    expect(Listino.prezzo('aiuto-scudo', 120), 90);
    expect(Listino.prezzo('esploratore', 250), 250);
    expect(Listino.premio('costellazione', 50), 80);
  });

  test('avvisi: lingua del giocatore, ripiego inglese, interruttore', () {
    AspettoRemoto.imposta(regole: {'avviso.natale': _avviso, 'avviso.vuoto': {'icona': 'info'}});
    expect(AvvisoHome.attivi().map((a) => a.titolo), ['Torneo di Natale']);
    Lingua.codice.value = 'de';
    expect(AvvisoHome.attivi().single.titolo, 'Christmas tournament');
    expect(AvvisoHome.attivi().single.tasto, 'Read the rules');
    AspettoRemoto.imposta(regole: {'avviso.natale': _avviso, 'funzioni.avvisi_home': false});
    expect(AvvisoHome.attivi(), isEmpty);
  });

  testWidgets('avviso in Home: si chiude e resta chiuso; il tasto apre la pagina', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    AspettoRemoto.imposta(regole: {'avviso.natale': _avviso, 'pagina.natale': _pagina});
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: Scaffold(body: AvvisiHome(prefs: p))));
    expect(find.text('Torneo di Natale'), findsOneWidget);
    await tester.tap(find.text('Leggi le regole'));
    await tester.pumpAndSettle();
    expect(find.text('Regole del torneo'), findsOneWidget);
    expect(find.text('Come si gioca'), findsOneWidget);
    expect(find.text('Vai ai tornei'), findsOneWidget);
    Navigator.of(tester.element(find.text('Come si gioca'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(find.text('Torneo di Natale'), findsNothing);
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: Scaffold(body: AvvisiHome(key: UniqueKey(), prefs: p))));
    expect(find.text('Torneo di Natale'), findsNothing);
  });

  testWidgets('Home con avviso in cima e pannello «Home e avvisi»', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final dati = Directory.systemTemp.createTempSync('contenuti');
    addTearDown(() => dati.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Percorsi(dati.path);
    SharedPreferences.setMockInitialValues({'affinity-percorso-ospite-solo': 10, 'affinity-percorso-ospite-vittorie': 10});
    final g = (await tester.runAsync(Gioco.carica))!;
    AspettoRemoto.imposta(regole: {'avviso.natale': _avviso, 'pagina.natale': _pagina});
    await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: temaAffinity, home: SchermataHome(gioco: g)));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey('home-oggi')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Torneo di Natale'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_contenuti/1_home_avviso.png'));
    // la pagina come la vede il giocatore
    await tester.ensureVisible(find.text('Leggi le regole'));
    await tester.pump();
    await tester.tap(find.text('Leggi le regole'), warnIfMissed: true);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Come si gioca'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_contenuti/2_pagina.png'));

    // pannello: elenco, nuovo avviso, ordine
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), debugShowCheckedModeBanner: false, theme: temaAffinity,
        home: Scaffold(appBar: AppBar(title: const Text('Aspetto')), body: ContenutiAdmin(gioco: g, regoleProva: {
          'avviso.natale': {'valore': _avviso, 'al': DateTime.now().add(const Duration(days: 20)).toIso8601String()},
          'pagina.natale': {'valore': _pagina},
        }))));
    for (var i = 0; i < 20 && find.text('Nuovo avviso').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.text('Nuovo avviso'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.enterText(find.byType(TextField).first, 'Torneo di Natale');
    await tester.enterText(find.byType(TextField).at(1), 'Stasera alle 21 si gioca per la coppa d\'inverno.');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Il tasto apre'), findsOneWidget);
    // l'anteprima cambia mentre si scrive
    expect(find.text('Stasera alle 21 si gioca per la coppa d\'inverno.'), findsNWidgets(2));
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_contenuti/3_nuovo_avviso.png'));
    await tester.pageBack();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('Ordine'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Frase del giorno'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_contenuti/4_ordine.png'));
    await tester.ensureVisible(find.text('Prezzi e premi'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Prezzi e premi'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Premi', skipOffstage: false), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_contenuti/5_prezzi.png'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
