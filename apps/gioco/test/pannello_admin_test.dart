// Pannello admin più comodo (dicembre 2026): numerini sulle voci, registro delle azioni, backup visibile.
// Foto (facoltative): FOTO=1 flutter test --update-goldens test/pannello_admin_test.dart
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

  test('quandoAdmin: oggi, ieri, altri giorni', () {
    final ora = DateTime(2026, 12, 7, 10, 0);
    expect(quandoAdmin(DateTime(2026, 12, 7, 9, 55), adesso: ora), '5 min fa');
    expect(quandoAdmin(DateTime(2026, 12, 7, 3, 2), adesso: ora), 'oggi alle 03:02');
    expect(quandoAdmin(DateTime(2026, 12, 6, 21, 40), adesso: ora), 'ieri alle 21:40');
    expect(quandoAdmin(DateTime(2026, 12, 4, 8, 5), adesso: ora), 'il 4/12 alle 08:05');
  });

  testWidgets('home admin: numerini rossi, riepilogo, backup e registro', (tester) async {
    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    PathProviderPlatform.instance = _Percorsi(Directory.systemTemp.createTempSync('admin').path);
    SharedPreferences.setMockInitialValues({});
    late Gioco g;
    await tester.runAsync(() async => g = await Gioco.carica());
    final adesso = DateTime.now();
    final numerini = {
      'enigmi': 14, 'proposte': 2, 'segnalati': 3, 'categorie': 0, 'casi': 2, 'parole': 0, 'problemi': 1, 'errori': 4,
      'backup': {'data': 'ieri', 'quando': adesso.subtract(const Duration(minutes: 7)).toUtc().toIso8601String(), 'quanti': 7},
      'ultimaAzione': {'azione': 'enigma aehtra-812 approvato', 'chi': 'andrei', 'quando': adesso.subtract(const Duration(minutes: 12)).millisecondsSinceEpoch},
      'imbuto': {'giorni': 7, 'inst': 80, 'gioc': 62, 'trov': 40, 'g2': 18, 'g2Su': 60, 'oggi': {'inst': 9, 'gioc': 7, 'trov': 5}},
    };
    final registro = [
      for (final (min, az, chi) in [
        (12, 'enigma aehtra-812 approvato', 'andrei'),
        (15, 'regalo a @giulia (200 monete)', 'andrei'),
        (40, 'approvati in blocco 18 enigmi verdi', 'andrei'),
        (65, 'indizio 3 corretto in aehtra-790', 'andrei'),
        (60 * 20, 'backup fatto a mano', 'andrei'),
        (60 * 26, 'enigma aehtra-701 eliminato', 'andrei'),
        (60 * 27, 'caso gc-31 → ok', 'andrei'),
      ])
        {'azione': az, 'chi': chi, 'quando': adesso.subtract(Duration(minutes: min)).millisecondsSinceEpoch},
    ];
    final backup = [
      for (var i = 0; i < 4; i++)
        {
          'data': 'notte-$i',
          'quando': adesso.subtract(Duration(minutes: 7, days: i)).toUtc().toIso8601String(),
          'chiavi': {'utenti': 1840 - i * 12, 'raccolta': 9620 - i * 40},
        },
    ];
    Widget pannello(int scheda, bool dettaglio) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: temaAffinity,
          home: SchermataAdmin(gioco: g, numeriniProva: numerini, registroProva: registro, backupProva: backup, schedaIniziale: scheda, dettaglio: dettaglio),
        );
    Future<void> aspetta() async {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 900));
    }

    await tester.pumpWidget(pannello(0, false));
    await aspetta();
    // riquadro «Oggi»: le cose da guardare, ognuna apre la sua sezione
    expect(find.text('14 enigmi da decidere'), findsOneWidget);
    expect(find.text('3 segnalazioni'), findsOneWidget);
    // riquadro «Nuovi giocatori»: installati > prima partita > prima parola > giorno dopo
    expect(find.text('Prima parola'), findsOneWidget);
    expect(find.text('40 · 50%'), findsOneWidget);
    // riquadro «Problemi»
    expect(find.text('1 problema segnalato · 4 errori nuovi dell’app'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_pannello/1_home_numerini.png'));
    // sezioni chiuse con il numerino di quante cose aspettano dentro (Contenuti: 14 + 3 + 2)
    await tester.scrollUntilVisible(find.byKey(const ValueKey('sezione-Contenuti')), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('19'), findsOneWidget);
    // La sezione successiva può ancora essere fuori dalla porzione costruita della lista.
    final giocatori = find.byKey(const ValueKey('sezione-Giocatori'));
    await tester.scrollUntilVisible(giocatori, 180, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    expect(giocatori.hitTestable(), findsOneWidget);
    await tester.tap(giocatori);
    await aspetta();
    await tester.scrollUntilVisible(find.text('Diagnostica'), 300, scrollable: find.byType(Scrollable).first);
    await aspetta();
    expect(find.text('5'), findsNWidgets(2)); // 1 problema + 4 errori nuovi (sezione e voce)
    await tester.scrollUntilVisible(find.byKey(const ValueKey('sezione-Impostazioni')), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const ValueKey('sezione-Impostazioni')));
    await aspetta();
    await tester.scrollUntilVisible(find.text('Registro azioni'), 300, scrollable: find.byType(Scrollable).first);
    await aspetta();
    expect(find.textContaining('Ultimo '), findsOneWidget);
    expect(find.textContaining('Ultima: enigma aehtra-812 approvato'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_pannello/2_home_sicurezza.png'));

    await tester.pumpWidget(pannello(14, true));
    await aspetta();
    expect(find.text('regalo a @giulia (200 monete)'), findsOneWidget);
    expect(find.text('Oggi').evaluate().length + find.text('Ieri').evaluate().length, greaterThan(0));
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_pannello/3_registro.png'));

    await tester.pumpWidget(pannello(15, true));
    await aspetta();
    expect(find.text('Dove stanno'), findsOneWidget);
    expect(find.text('Fai un backup adesso'), findsOneWidget);
    expect(find.text('Ripristina'), findsNWidgets(4));
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_pannello/4_backup.png'));
  });
}
